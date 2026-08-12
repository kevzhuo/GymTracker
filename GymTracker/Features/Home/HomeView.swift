import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Workout.date, order: .reverse) private var workouts: [Workout]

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
    @ScaledMetric(relativeTo: .largeTitle) private var streakNumeral: CGFloat = 48

    var body: some View {
        NavigationStack {
            ZStack {
                GymBackground()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        header
                        heatmapCard
                        recentSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("GymTracker")
            .navigationBarTitleDisplayMode(.large)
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

    private var streak: Int {
        let days = Set(workouts.map { $0.date.startOfDay })
        // Today isn't over yet, so a not-yet-logged today shouldn't break a streak:
        // if there's no workout today, count back from yesterday. The streak only
        // ends once a full day passes with nothing logged.
        let today = Date().startOfDay
        var cursor = days.contains(today) ? today : today.adding(days: -1)
        var count = 0
        while days.contains(cursor) {
            count += 1
            cursor = cursor.adding(days: -1)
        }
        return count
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
        let cutoff = Date().startOfDay.adding(days: -6)
        let count = Set(
            workouts
                .map { $0.date.startOfDay }
                .filter { $0 >= cutoff }
        ).count
        return count == 0
            ? "No sessions this week — time to move"
            : "\(count) \(count == 1 ? "session" : "sessions") this week"
    }

    private var heatmapCard: some View {
        GTCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Activity")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Text("Last 52 weeks")
                        .font(.caption)
                        .foregroundStyle(Theme.textTertiary)
                }
                HeatmapView(
                    workouts: workouts,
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

