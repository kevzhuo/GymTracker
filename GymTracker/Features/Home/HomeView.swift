import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var context
    /// Finished workouts only — an abandoned session must not extend the streak
    /// or paint a square on the heatmap.
    @Query(filter: #Predicate<Workout> { $0.isFinished },
           sort: \Workout.date, order: .reverse) private var workouts: [Workout]

    /// Sessions started but never finished. Surfaced as a resume banner so an
    /// interrupted workout is recoverable instead of stranded.
    @Query(filter: #Predicate<Workout> { !$0.isFinished },
           sort: \Workout.date, order: .reverse) private var unfinished: [Workout]

    struct DaySelection: Identifiable {
        let date: Date
        let workouts: [Workout]
        var id: TimeInterval { date.timeIntervalSinceReferenceDate }
    }

    /// A day chosen via the heatmap's long-press, awaiting a category/template.
    struct PendingLog: Identifiable {
        let date: Date
        var id: TimeInterval { date.timeIntervalSinceReferenceDate }
    }

    @State private var selection: DaySelection?
    @State private var navWorkout: Workout?
    @State private var pendingLog: PendingLog?
    @State private var activeWorkout: Workout?
    @State private var undo: UndoToast?
    @ScaledMetric(relativeTo: .largeTitle) private var streakNumeral: CGFloat = 48

    /// How far back the heatmap looks. Persisted, so the choice survives a relaunch.
    @AppStorage("heatmapRange") private var heatmapRange: HeatmapRange = .year

    /// The one "now" this screen uses — the streak, the week line and the heatmap
    /// all read it. Held in state rather than recomputed from `Date()` inside the
    /// body so a session left open across midnight actually rolls over.
    @State private var today: Date = Date().startOfDay
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            ZStack {
                GymBackground()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        header
                        sessionCallToAction
                        heatmapCard
                        recentSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("GymTracker")
            .navigationBarTitleDisplayMode(.large)
            // Fires while the app is running; the scenePhase pass covers a day
            // that turned over while it was backgrounded.
            .onReceive(
                NotificationCenter.default
                    .publisher(for: .NSCalendarDayChanged)
                    .receive(on: RunLoop.main)   // not guaranteed to arrive on main
            ) { _ in
                refreshToday()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { refreshToday() }
            }
            .undoToast($undo)
            .sheet(item: $selection) { sel in
                DayDetailSheet(
                    date: sel.date,
                    workouts: sel.workouts
                ) { workout in
                    selection = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        navWorkout = workout
                    }
                }
            }
            .navigationDestination(item: $navWorkout) { workout in
                WorkoutDetailView(workout: workout)
            }
            .navigationDestination(item: $activeWorkout) { workout in
                ActiveSessionView(workout: workout)
            }
            .sheet(item: $pendingLog) { pending in
                StartSessionSheet(date: pending.date) { workout in
                    pendingLog = nil
                    // Let the sheet finish dismissing before pushing, or the
                    // navigation is swallowed mid-transition.
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        activeWorkout = workout
                    }
                }
            }
        }
    }

    /// Re-reads the clock. Guarded: assigning an equal value to `@State` still
    /// invalidates the view, and this runs on every foreground.
    private func refreshToday() {
        let start = Date().startOfDay
        if start != today { today = start }
    }

    private var streak: Int {
        let days = Set(workouts.map { $0.date.startOfDay })
        // Today isn't over yet, so a not-yet-logged today shouldn't break a streak:
        // if there's no workout today, count back from yesterday. The streak only
        // ends once a full day passes with nothing logged.
        let from = days.contains(today) ? today : today.adding(days: -1)
        return HeatmapCalendar.streak(in: days, endingAt: from)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(greeting)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(streak)")
                    .font(Theme.display(streakNumeral, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .contentTransition(.numericText())
                    .accessibilityLabel("\(streak) day streak")
                Text("day streak")
                    .font(.title3.weight(.medium))
                    .foregroundStyle(Theme.textSecondary)
                    .accessibilityHidden(true)
                Spacer()
                if streak > 0 {
                    Image(systemName: "flame.fill")
                        .font(.title)
                        .foregroundStyle(
                            LinearGradient(colors: [Theme.accent, Color(hex: "#D9603C")],
                                           startPoint: .top, endPoint: .bottom)
                        )
                        .shadow(color: Theme.accent.opacity(0.55), radius: 14, x: 0, y: 0)
                        .accessibilityHidden(true)
                }
            }
            if !workouts.isEmpty {
                Text(weekSummary)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Theme.textTertiary)
                    .padding(.top, 2)
            }
        }
        .padding(.top, 8)
    }

    /// Workouts logged in the last 7 days, for a glanceable "this week" line.
    private var weekSummary: String {
        let cutoff = today.adding(days: -6)
        let count = Set(
            workouts
                .map { $0.date.startOfDay }
                .filter { $0 >= cutoff }
        ).count
        return count == 0
            ? "No sessions this week — time to move"
            : "\(count) \(count == 1 ? "session" : "sessions") this week"
    }

    /// One slot, two jobs: recover an interrupted session, or start a new one.
    /// Home previously had no way to begin a workout at all.
    @ViewBuilder
    private var sessionCallToAction: some View {
        if let session = unfinished.first {
            resumeBanner(session)
        } else if let last = workouts.first {
            repeatButton(last)
        }
    }

    private func resumeBanner(_ session: Workout) -> some View {
        GTCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    CategoryAvatar(
                        emoji: session.category?.emoji ?? "🏋️",
                        colorHex: session.category?.colorHex ?? "#E8B04B",
                        size: 44,
                        shape: .roundedRect
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Session in progress")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Theme.accent)
                        Text(session.category?.name ?? "Workout")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Text(sessionSummary(session))
                            .font(.caption)
                            .foregroundStyle(Theme.textTertiary)
                    }
                    Spacer()
                }
                HStack(spacing: 10) {
                    Button {
                        Haptics.impact(.medium)
                        activeWorkout = session
                    } label: {
                        Text("Resume")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Color(hex: "#241B07"))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(Theme.accent))
                    }
                    .buttonStyle(.plain)

                    Button {
                        discard(session)
                    } label: {
                        Text("Discard")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                            .padding(.vertical, 10)
                            .padding(.horizontal, 18)
                            .background(Capsule().fill(Theme.surfaceElevated))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                .strokeBorder(Theme.accent.opacity(0.3), lineWidth: 1)
        )
    }

    private func repeatButton(_ last: Workout) -> some View {
        Button {
            Haptics.impact(.medium)
            repeatWorkout(last)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.headline)
                    .foregroundStyle(Theme.accent)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Repeat \(last.category?.name ?? "last workout")")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(sessionSummary(last))
                        .font(.caption)
                        .foregroundStyle(Theme.textTertiary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 14)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous)
                    .fill(Theme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous)
                    .strokeBorder(Theme.stroke, lineWidth: 1)
            )
        }
        .buttonStyle(.pressable)
    }

    private func sessionSummary(_ workout: Workout) -> String {
        let exercises = workout.exercises.count
        let sets = workout.totalSets
        if exercises == 0 { return "Nothing logged yet" }
        return "\(exercises) \(exercises == 1 ? "exercise" : "exercises") · \(sets) \(sets == 1 ? "set" : "sets")"
    }

    private func discard(_ session: Workout) {
        Haptics.impact(.medium)
        let snapshot = WorkoutSnapshot(session)
        withAnimation { context.delete(session) }
        try? context.save()
        undo = UndoToast(message: "Session discarded") {
            // Restores as an unfinished session so it returns to this banner
            // rather than jumping into History as a completed workout.
            snapshot.restore(into: context, isFinished: false)
        }
    }

    /// Start a fresh session pre-filled with the previous workout's structure —
    /// same exercises and weights, nothing marked done yet.
    private func repeatWorkout(_ source: Workout) {
        let new = Workout(date: .now, isFinished: false, category: source.category)
        context.insert(new)
        for ex in source.exercises.sorted(by: { $0.order < $1.order }) {
            let newEx = Exercise(name: ex.name, order: ex.order, kind: ex.kind, workout: new)
            context.insert(newEx)
            new.exercises.append(newEx)
            for set in ex.sortedSets {
                let newSet = ExerciseSet(reps: set.reps, weight: set.weight, order: set.order,
                                         seconds: set.seconds, isDone: false, exercise: newEx)
                context.insert(newSet)
                newEx.sets.append(newSet)
            }
        }
        try? context.save()
        activeWorkout = new
    }

    private var heatmapCard: some View {
        GTCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Activity")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                rangePicker
                HeatmapView(
                    workouts: workouts,
                    weeks: heatmapRange.weeks,
                    today: today,
                    rangeLabel: heatmapRange.longLabel,
                    onDayTap: { day, dayWorkouts in
                        selection = DaySelection(date: day, workouts: dayWorkouts)
                    },
                    onLogDay: { day in
                        Haptics.impact(.light)
                        pendingLog = PendingLog(date: day)
                    }
                )
            }
        }
    }

    /// Its own row rather than trailing the title: at large Dynamic Type three
    /// chips alone are wider than the card.
    private var rangePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(HeatmapRange.allCases) { range in
                    SelectableChip(
                        label: range.chipLabel,
                        isSelected: heatmapRange == range,
                        accessibilityLabel: "Last \(range.longLabel)"
                    ) {
                        withAnimation(.spring(response: 0.3)) { heatmapRange = range }
                    }
                }
            }
            .padding(.trailing, 4)
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                if !workouts.isEmpty {
                    NavigationLink {
                        HistoryView()
                    } label: {
                        Text("See all")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Theme.accent)
                    }
                }
            }
            if workouts.isEmpty {
                GTCard {
                    EmptyStateView(
                        icon: "dumbbell.fill",
                        title: "No workouts yet",
                        message: "Head to the Log tab to start your first session."
                    )
                }
            } else {
                ForEach(Array(workouts.prefix(5))) { workout in
                    NavigationLink {
                        WorkoutDetailView(workout: workout)
                    } label: {
                        WorkoutRowCard(workout: workout)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: .now)
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default: return "Late night grind"
        }
    }
}

