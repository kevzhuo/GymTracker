import SwiftUI
import SwiftData

struct ActiveSessionView: View {
    /// `.active` = logging a fresh session; `.edit` = editing a saved workout.
    enum SessionMode { case active, edit }

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @Bindable var workout: Workout
    var mode: SessionMode = .active
    /// Finished workouts only — an in-progress session (this one, or one
    /// abandoned earlier) must not feed its own "last time" hints or PR baseline.
    @Query(filter: #Predicate<Workout> { $0.isFinished },
           sort: \Workout.date, order: .reverse) private var allWorkouts: [Workout]
    @Query(sort: \WorkoutCategory.createdAt) private var categories: [WorkoutCategory]

    @AppStorage("weightUnit") private var unit: WeightUnit = .lb

    @AppStorage("bodyWeightLb") private var bodyWeightLb: Double = 0
    @State private var saveIssue: String?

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
        .onAppear {
            // A draft can also be resumed and finished from Home while this
            // tab is off screen. Never offer to discard a saved workout.
            if !isEditing && workout.isFinished && prRecords.isEmpty { dismiss() }
        }
        .navigationTitle(isEditing ? "Edit Workout" : "Active Session")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Active mode only: a destructive Cancel that discards the new session.
            // Edit mode deliberately omits it so a saved workout can never be deleted here.
            if !isEditing && !workout.isFinished {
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
        .alert("Workout not saved", isPresented: Binding(
            get: { saveIssue != nil }, set: { if !$0 { saveIssue = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(saveIssue ?? "")
        }
        .undoToast($undo)
        .sheet(isPresented: $showingAddExercise) {
            AddExerciseSheet { name, kind in
                addExercise(name: name, kind: kind)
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
        let done = workout.completedSets
        let total = workout.totalSets
        let volume = workout.totalVolume(bodyWeight: bodyWeightLb, completedOnly: true)
        return GTCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    CategoryAvatar(emoji: workout.category?.emoji ?? "🏋️",
                                   colorHex: workout.category?.colorHex ?? "#E8B04B", size: 48)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(workout.category?.name ?? "Workout")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Text(total == 0 ? "Add an exercise to begin" : "\(done) of \(total) sets done")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Spacer(minLength: 0)
                    if volume > 0 {
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("Volume")
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                            Text(unit.formatted(volume))
                                .font(.subheadline.monospacedDigit().bold())
                                .foregroundStyle(Theme.accent)
                        }
                    }
                }
                if total > 0 {
                    ProgressView(value: Double(done), total: Double(total))
                        .tint(done == total ? Theme.success : Theme.accent)
                        .accessibilityHidden(true)
                }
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
    private func exerciseBlock(_ exercise: Exercise, priorByExercise: [PriorKey: [SetRow.Prior]]) -> some View {
        GTCard {
            VStack(alignment: .leading, spacing: 12) {
                ExerciseHeader(
                    exercise: exercise,
                    onDelete: { pendingDeleteExercise = exercise }
                )
                let priorSets = priorByExercise[PriorKey(name: normalizedKey(exercise.name), kind: exercise.kind)] ?? []
                VStack(spacing: 8) {
                    ForEach(Array(exercise.sortedSets.enumerated()), id: \.element.id) { idx, set in
                        let last = idx < priorSets.count ? priorSets[idx] : nil
                        SetRow(
                            index: idx,
                            set: set,
                            kind: exercise.kind,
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

    private struct PriorKey: Hashable {
        let name: String
        let kind: ExerciseKind
    }

    /// A timed hold and a weighted exercise can share a name. Only offer
    /// values that match the fields being edited.
    private var lastTimeByExercise: [PriorKey: [SetRow.Prior]] {
        var result: [PriorKey: [SetRow.Prior]] = [:]
        for w in allWorkouts where w.id != workout.id {
            for ex in w.exercises {
                let key = PriorKey(name: normalizedKey(ex.name), kind: ex.kind)
                guard !key.name.isEmpty, result[key] == nil,
                      ex.sets.contains(where: { $0.hasData(for: ex.kind) }) else { continue }
                result[key] = ex.sortedSets.map {
                    SetRow.Prior(reps: $0.reps, weight: $0.weight, seconds: $0.seconds)
                }
            }
        }
        return result
    }

    /// The kind most recently used for a given exercise name, so re-adding a
    /// known exercise doesn't make the user re-pick "bodyweight" every time.
    private var lastKindByExercise: [String: ExerciseKind] {
        var result: [String: ExerciseKind] = [:]
        for w in allWorkouts {
            for ex in w.exercises {
                let key = normalizedKey(ex.name)
                guard !key.isEmpty, result[key] == nil else { continue }
                result[key] = ex.kind
            }
        }
        return result
    }

    private func applyLast(_ last: SetRow.Prior, to set: ExerciseSet) {
        Haptics.impact(.light)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            set.reps = last.reps
            set.weight = last.weight
            set.seconds = last.seconds
            set.isDone = true
        }
    }

    private func addExercise(name: String, kind: ExerciseKind?) {
        let order = (workout.exercises.map(\.order).max() ?? -1) + 1
        let key = normalizedKey(name)
        // An explicit choice wins; otherwise reuse however this exercise was
        // logged last time, falling back to weighted for a brand-new name.
        let resolvedKind = kind ?? lastKindByExercise[key] ?? .weighted
        let ex = Exercise(name: name, order: order, kind: resolvedKind, workout: workout)
        context.insert(ex)
        workout.exercises.append(ex)
        // Auto-add first set; pre-fill from last time if available.
        let prior = lastTimeByExercise[PriorKey(name: key, kind: resolvedKind)]?.first
        let firstSet = ExerciseSet(
            reps: resolvedKind == .duration ? 0 : (prior?.reps ?? 8),
            weight: 0,
            order: 0,
            seconds: resolvedKind == .duration ? (prior?.seconds ?? 0) : 0,
            isDone: false,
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
            seconds: last?.seconds ?? 0,
            isDone: false,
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
        do {
            if isEditing {
                // Keep the chosen date and every historical set, even if unchecked.
                try context.save()
                Haptics.notify(.success)
                dismiss()
                return
            }
            guard !workout.isFinished else { return }
            if let issue = workout.finishIssue {
                saveIssue = issue
                return
            }
            try WorkoutFactory.finish(workout, in: context)
        } catch {
            saveIssue = "Couldn’t save your workout. Please try again."
            return
        }
        undo = nil

        let records = detectPRs()
        if records.isEmpty {
            Haptics.notify(.success)
            dismiss()
        } else {
            Haptics.notify(.success)
            withAnimation { prRecords = records }
        }
    }

    /// A PR = a new best vs. all prior workouts, measured in whatever unit the
    /// exercise's kind tracks: heaviest weight, most reps, or longest hold.
    /// Comparing per kind is what lets pull-ups and planks set records at all —
    /// they have no weight to compare.
    ///
    /// Requires prior history for that exercise so it never fires on a first log.
    /// Only compares against history of the *same* kind, so switching an exercise
    /// from weighted to bodyweight doesn't manufacture a bogus record.
    private func detectPRs() -> [PRRecord] {
        // `finishWorkout` flips `isFinished` before calling this, so the session
        // now satisfies `allWorkouts`' predicate and can appear in its own
        // history. The `w.id != currentId` guards below are load-bearing: without
        // them the current best becomes part of `historicalBest` and no PR ever
        // fires again. Don't "simplify" them away.
        let currentId = workout.id
        var results: [PRRecord] = []
        for ex in workout.exercises {
            let key = normalizedKey(ex.name)
            guard !key.isEmpty else { continue }
            let currentBest = ex.bestMetric
            guard currentBest > 0 else { continue }

            var historicalBest = 0.0
            var hadHistory = false
            for w in allWorkouts where w.id != currentId {
                for hx in w.exercises
                where normalizedKey(hx.name) == key && hx.kind == ex.kind {
                    let m = hx.bestMetric
                    if m > 0 {
                        hadHistory = true
                        historicalBest = max(historicalBest, m)
                    }
                }
            }
            if hadHistory && currentBest > historicalBest {
                results.append(PRRecord(
                    exercise: ex.name,
                    value: currentBest,
                    previous: historicalBest,
                    kind: ex.kind
                ))
            }
        }
        return results
    }

    private func cancelSession() {
        guard !workout.isFinished else { return }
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
