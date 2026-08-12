import SwiftUI
import SwiftData

struct ActiveSessionView: View {
    /// `.active` = logging a fresh session; `.edit` = editing a saved workout.
    enum SessionMode { case active, edit }

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @Bindable var workout: Workout
    var mode: SessionMode = .active
    @Query(sort: \Workout.date, order: .reverse) private var allWorkouts: [Workout]
    @Query(sort: \WorkoutCategory.createdAt) private var categories: [WorkoutCategory]

    @AppStorage("weightUnit") private var unit: WeightUnit = .lb

    private var isEditing: Bool { mode == .edit }

    @State private var showingAddExercise = false

    @State private var showCancelConfirm = false
    @State private var prRecords: [PRRecord] = []
    @State private var pendingDeleteExercise: Exercise?
    @State private var undo: UndoToast?

    var body: some View {
        ZStack {
            GymBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if isEditing { editHeader } else { header }

                    // Build the "last time" lookup once per render instead of
                    // rescanning all history inside every exercise block.
                    let priorByExercise = lastTimeByExercise
                    ForEach(workout.exercises.sorted(by: { $0.order < $1.order })) { exercise in
                        exerciseBlock(exercise, priorByExercise: priorByExercise)
                    }

                    DashedAddButton(title: "Add exercise") {
                        Haptics.selection()
                        showingAddExercise = true
                    }

                    PrimaryButton(title: isEditing ? "Done" : "Finish workout", systemImage: "checkmark", tint: Theme.success) {
                        finishWorkout()
                    }
                    .padding(.top, 4)
                }
                .padding(20)
            }
        }
        .navigationTitle(isEditing ? "Edit Workout" : "Active Session")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Active mode only: a destructive Cancel that discards the new session.
            // Edit mode deliberately omits it so a saved workout can never be deleted here.
            if !isEditing {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel", role: .destructive) { showCancelConfirm = true }
                        .foregroundStyle(Theme.danger)
                }
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { hideKeyboard() }
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
        }
        .confirmationDialog("Discard this session?", isPresented: $showCancelConfirm, titleVisibility: .visible) {
            Button("Discard workout", role: .destructive) { cancelSession() }
            Button("Keep going", role: .cancel) {}
        } message: {
            Text("Your logged sets won't be saved.")
        }
        .confirmationDialog(
            "Delete this exercise?",
            isPresented: Binding(get: { pendingDeleteExercise != nil },
                                 set: { if !$0 { pendingDeleteExercise = nil } }),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let ex = pendingDeleteExercise { deleteExercise(ex) }
            }
            Button("Cancel", role: .cancel) { pendingDeleteExercise = nil }
        } message: {
            Text("All of its sets will be removed from this session.")
        }
        .undoToast($undo)
        .sheet(isPresented: $showingAddExercise) {
            AddExerciseSheet { name in
                addExercise(name: name)
            }
        }
        .overlay {
            if !prRecords.isEmpty {
                PRCelebrationView(records: prRecords, unit: unit) {
                    prRecords = []
                    dismiss()
                }
            }
        }
    }

    private var header: some View {
        GTCard {
            HStack(spacing: 14) {
                if let category = workout.category {
                    CategoryAvatar(emoji: category.emoji, colorHex: category.colorHex, size: 52)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(category.name)
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Text("\(workout.exercises.count) exercises · \(workout.totalSets) sets")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                Spacer()
            }
        }
    }

    /// Edit-mode header: lets the user fix the workout's date and category live.
    private var editHeader: some View {
        GTCard {
            VStack(alignment: .leading, spacing: 14) {
                DatePicker(
                    "Date",
                    selection: $workout.date,
                    in: ...Date(),
                    displayedComponents: [.date, .hourAndMinute]
                )
                .tint(Theme.accent)
                .foregroundStyle(Theme.textPrimary)

                if !categories.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Category")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.textTertiary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(categories) { category in
                                    SelectableChip(
                                        label: "\(category.emoji) \(category.name)",
                                        fillColor: Color(hex: category.colorHex),
                                        isSelected: workout.category?.id == category.id
                                    ) {
                                        workout.category = category
                                        try? context.save()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func exerciseBlock(_ exercise: Exercise, priorByExercise: [String: [(reps: Int, weight: Double)]]) -> some View {
        GTCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(exercise.name)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Button(role: .destructive) {
                        pendingDeleteExercise = exercise
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(Theme.danger.opacity(0.7))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Delete exercise, \(exercise.name)")
                }
                let priorSets = priorByExercise[normalizedKey(exercise.name)] ?? []
                VStack(spacing: 8) {
                    ForEach(Array(exercise.sortedSets.enumerated()), id: \.element.id) { idx, set in
                        let last = idx < priorSets.count ? priorSets[idx] : nil
                        SetRow(
                            index: idx,
                            set: set,
                            lastTime: last,
                            unit: unit,
                            onUseLast: last.map { l in { applyLast(l, to: set) } },
                            onDelete: { deleteSet(set, from: exercise) }
                        )
                    }
                }
                Button {
                    addSet(to: exercise)
                } label: {
                    HStack {
                        Image(systemName: "plus")
                        Text("Add set")
                            .font(.subheadline.weight(.medium))
                    }
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 14)
                    .background(
                        Capsule().fill(Theme.surfaceElevated)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func normalizedKey(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespaces).lowercased()
    }

    /// Map of exercise name → the sets logged the most recent OTHER time that
    /// exercise was performed with at least one weight > 0, as (reps, weight)
    /// tuples in order. Skipping all-zero-weight matches avoids surfacing stale
    /// template-default rows where the user never entered a weight.
    ///
    /// Built in a single pass over `allWorkouts` (already date-descending) so the
    /// active session doesn't rescan all history once per exercise on every render.
    private var lastTimeByExercise: [String: [(reps: Int, weight: Double)]] {
        let currentId = workout.id
        var result: [String: [(reps: Int, weight: Double)]] = [:]
        for w in allWorkouts where w.id != currentId {
            // Only the first same-named exercise in a workout counts (mirrors the
            // previous `first(where:)`); a name resolved by a newer workout is final.
            var seenThisWorkout = Set<String>()
            for ex in w.exercises {
                let key = normalizedKey(ex.name)
                guard !key.isEmpty, seenThisWorkout.insert(key).inserted, result[key] == nil else { continue }
                guard ex.sets.contains(where: { $0.weight > 0 }) else { continue }
                result[key] = ex.sortedSets.map { ($0.reps, $0.weight) }
            }
        }
        return result
    }

    private func applyLast(_ last: (reps: Int, weight: Double), to set: ExerciseSet) {
        Haptics.impact(.light)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            set.reps = last.reps
            set.weight = last.weight
        }
    }

    private func addExercise(name: String) {
        let order = (workout.exercises.map(\.order).max() ?? -1) + 1
        let ex = Exercise(name: name, order: order, workout: workout)
        context.insert(ex)
        workout.exercises.append(ex)
        // Auto-add first set; pre-fill from last time if available.
        let prior = lastTimeByExercise[normalizedKey(name)]?.first
        let firstSet = ExerciseSet(
            reps: prior?.reps ?? 8,
            weight: 0,
            order: 0,
            exercise: ex
        )
        context.insert(firstSet)
        ex.sets.append(firstSet)
        try? context.save()
        Haptics.impact(.light)
    }

    private func addSet(to exercise: Exercise) {
        let nextOrder = (exercise.sets.map(\.order).max() ?? -1) + 1
        let last = exercise.sortedSets.last
        let newSet = ExerciseSet(
            reps: last?.reps ?? 8,
            weight: last?.weight ?? 0,
            order: nextOrder,
            exercise: exercise
        )
        context.insert(newSet)
        exercise.sets.append(newSet)
        try? context.save()
        Haptics.impact(.light)
    }

    private func deleteExercise(_ exercise: Exercise) {
        Haptics.impact(.medium)
        withAnimation { context.delete(exercise) }
        try? context.save()
        pendingDeleteExercise = nil
    }

    /// Delete a set immediately but offer an undo (single set = low stakes).
    private func deleteSet(_ set: ExerciseSet, from exercise: Exercise) {
        Haptics.impact(.light)
        let reps = set.reps, weight = set.weight, order = set.order
        let seconds = set.seconds, wasDone = set.isDone
        withAnimation { context.delete(set) }
        try? context.save()
        undo = UndoToast(message: "Set deleted") {
            let restored = ExerciseSet(reps: reps, weight: weight, order: order,
                                       seconds: seconds, isDone: wasDone, exercise: exercise)
            context.insert(restored)
            exercise.sets.append(restored)
            try? context.save()
        }
    }

    private func finishWorkout() {
        // Prune empty sets and empty exercises.
        for exercise in workout.exercises {
            for set in exercise.sets where set.reps == 0 && set.weight == 0 {
                context.delete(set)
            }
        }
        for exercise in workout.exercises where exercise.sets.isEmpty {
            context.delete(exercise)
        }

        // Editing a saved workout: keep its original date (the user may have set it
        // explicitly), don't re-fire PR celebrations — just save and close.
        if isEditing {
            try? context.save()
            Haptics.notify(.success)
            dismiss()
            return
        }

        // Stamp the finish time only for sessions logged today. A backdated
        // session already carries the day the user chose, and overwriting it
        // here would silently drag every one of them onto today.
        if Calendar.current.isDateInToday(workout.date) {
            workout.date = .now
        }
        // Promotes the session out of the Home resume banner and into History,
        // the streak and the heatmap.
        workout.isFinished = true
        try? context.save()

        let records = detectPRs()
        if records.isEmpty {
            Haptics.notify(.success)
            dismiss()
        } else {
            Haptics.notify(.success)
            withAnimation { prRecords = records }
        }
    }

    /// A PR = a new best max-weight for an exercise vs. all prior workouts.
    /// Requires prior history for that exercise so it never fires on a user's first log.
    private func detectPRs() -> [PRRecord] {
        let currentId = workout.id
        var results: [PRRecord] = []
        for ex in workout.exercises {
            let key = ex.name.trimmingCharacters(in: .whitespaces).lowercased()
            guard !key.isEmpty else { continue }
            let currentMax = ex.sets.map(\.weight).max() ?? 0
            guard currentMax > 0 else { continue }

            var historicalBest = 0.0
            var hadHistory = false
            for w in allWorkouts where w.id != currentId {
                for hx in w.exercises
                where hx.name.trimmingCharacters(in: .whitespaces).lowercased() == key {
                    let m = hx.sets.map(\.weight).max() ?? 0
                    if m > 0 {
                        hadHistory = true
                        historicalBest = max(historicalBest, m)
                    }
                }
            }
            if hadHistory && currentMax > historicalBest {
                results.append(PRRecord(exercise: ex.name, weight: currentMax, previous: historicalBest))
            }
        }
        return results
    }

    private func cancelSession() {
        context.delete(workout)
        try? context.save()
        Haptics.impact(.medium)
        dismiss()
    }

    private func hideKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil
        )
    }
}
