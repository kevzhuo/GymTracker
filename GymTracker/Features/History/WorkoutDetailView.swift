import SwiftUI
import SwiftData

struct WorkoutDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var workout: Workout
    @AppStorage("weightUnit") private var unit: WeightUnit = .lb
    @AppStorage("bodyWeightLb") private var bodyWeightLb: Double = 0
    @State private var showingDeleteConfirm = false
    @State private var showingTemplateEditor = false
    @State private var showingEdit = false

    var body: some View {
        ZStack {
            GymBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    stats

                    if !workout.exercises.isEmpty {
                        Text("Exercises")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                            .padding(.top, 6)
                    }

                    ForEach(workout.exercises.sorted(by: { $0.order < $1.order })) { exercise in
                        exerciseCard(exercise)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Notes")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        TextField("Add notes…", text: $workout.notes, axis: .vertical)
                            .lineLimit(3...8)
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Theme.surface)
                            )
                            .foregroundStyle(Theme.textPrimary)
                    }
                    .padding(.top, 8)
                }
                .padding(20)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        Haptics.impact(.light)
                        showingEdit = true
                    } label: {
                        Label("Edit workout", systemImage: "pencil")
                    }

                    Button {
                        Haptics.impact(.light)
                        showingTemplateEditor = true
                    } label: {
                        Label("Save as template", systemImage: "doc.on.doc")
                    }
                    .disabled(workout.exercises.isEmpty)

                    Button(role: .destructive) {
                        showingDeleteConfirm = true
                    } label: {
                        Label("Delete workout", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundStyle(Theme.accent)
                }
            }
        }
        .confirmationDialog("Delete this workout?", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { deleteWorkout() }
            Button("Cancel", role: .cancel) {}
        }
        .sheet(isPresented: $showingEdit) {
            NavigationStack {
                ActiveSessionView(workout: workout, mode: .edit)
            }
        }
        .sheet(isPresented: $showingTemplateEditor) {
            TemplateEditorView(
                prefilledName: workout.category?.name ?? "Template",
                prefilledCategory: workout.category,
                prefilledExercises: workout.exercises
                    .sorted(by: { $0.order < $1.order })
                    .map { ex in
                        let first = ex.sortedSets.first
                        return (name: ex.name,
                                sets: max(ex.sets.count, 1),
                                reps: first?.reps ?? 8,
                                kind: ex.kind,
                                seconds: first?.seconds ?? 30)
                    }
            )
        }
    }

    private var header: some View {
        GTCard {
            HStack(spacing: 14) {
                CategoryAvatar(
                    emoji: workout.category?.emoji ?? "🏋️",
                    colorHex: workout.category?.colorHex ?? "#E8B04B",
                    size: 56
                )
                VStack(alignment: .leading, spacing: 4) {
                    Text(workout.category?.name ?? "Workout")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(workout.date.formatted(.dateTime.weekday(.wide).month().day().year()))
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
            }
        }
    }

    private var stats: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                StatTile(title: "Exercises", value: "\(workout.exercises.count)", icon: "list.bullet")
                StatTile(title: "Sets", value: "\(workout.totalSets)", icon: "rectangle.stack")
                StatTile(title: "Volume",
                         value: unit.formatted(workout.totalVolume(bodyWeight: bodyWeightLb)),
                         icon: "scalemass")
            }
            if workout.includesUncountedBodyweight(bodyWeight: bodyWeightLb) {
                Text("Set your body weight in Settings to count bodyweight exercises toward volume.")
                    .font(.caption)
                    .foregroundStyle(Theme.textTertiary)
            }
        }
    }

    @ViewBuilder
    private func exerciseCard(_ exercise: Exercise) -> some View {
        GTCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    // Editable so a typo can be corrected after the fact — it
                    // otherwise forks this exercise's history permanently.
                    ExerciseNameField(exercise: exercise)
                    Spacer()
                    Text("Best \(exercise.formattedBest(unit: unit))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.textTertiary)
                }
                VStack(spacing: 6) {
                    ForEach(Array(exercise.sortedSets.enumerated()), id: \.element.id) { idx, set in
                        HStack {
                            Text("Set \(idx + 1)")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(Theme.textTertiary)
                                .frame(width: 50, alignment: .leading)
                            Text(setDescription(set, kind: exercise.kind))
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            if let trailing = setTrailing(set, kind: exercise.kind) {
                                Text(trailing)
                                    .font(.subheadline.monospacedDigit().weight(.semibold))
                                    .foregroundStyle(Theme.textPrimary)
                            }
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Theme.surfaceElevated.opacity(0.55))
                        )
                    }
                }
            }
        }
    }

    /// Leading half of a set row — what was performed.
    private func setDescription(_ set: ExerciseSet, kind: ExerciseKind) -> String {
        switch kind {
        case .weighted, .bodyweight:
            return "\(set.reps) \(set.reps == 1 ? "rep" : "reps")"
        case .duration:
            return formatSeconds(set.seconds)
        }
    }

    /// Trailing half — the load, where one applies. Bodyweight sets with no
    /// added plate read "BW" rather than a misleading "0 lb".
    private func setTrailing(_ set: ExerciseSet, kind: ExerciseKind) -> String? {
        switch kind {
        case .weighted:
            return unit.formatted(set.weight)
        case .bodyweight:
            return set.weight > 0 ? "+\(unit.formatted(set.weight))" : "BW"
        case .duration:
            return nil
        }
    }

    private func deleteWorkout() {
        context.delete(workout)
        try? context.save()
        Haptics.notify(.warning)
        dismiss()
    }
}
