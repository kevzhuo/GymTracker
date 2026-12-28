import SwiftUI

/// Title row of an exercise card in the active session: editable name, how the
/// exercise is measured, set progress, and delete.
///
/// Split out from `ActiveSessionView` because renaming and changing the kind
/// both need a binding, and the parent iterates plain `Exercise` values.
struct ExerciseHeader: View {
    @Bindable var exercise: Exercise
    var onDelete: () -> Void

    private var completedCount: Int {
        exercise.sets.filter(\.isDone).count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                ExerciseNameField(exercise: exercise)

                kindMenu

                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                        .foregroundStyle(Theme.danger.opacity(0.7))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Delete exercise, \(exercise.name)")
            }

            if !exercise.sets.isEmpty {
                Text("\(completedCount) of \(exercise.sets.count) done")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(completedCount == exercise.sets.count
                                     ? Theme.success : Theme.textTertiary)
                    .contentTransition(.numericText())
                    .accessibilityLabel("\(completedCount) of \(exercise.sets.count) sets completed")
            }
        }
    }

    /// How this exercise is measured. Changing it reshapes the set rows, so it
    /// sits right next to the name rather than buried in a menu elsewhere.
    private var kindMenu: some View {
        Menu {
            Picker("Measured by", selection: $exercise.kind) {
                ForEach(ExerciseKind.allCases) { kind in
                    Label(kind.label, systemImage: kind.symbolName).tag(kind)
                }
            }
        } label: {
            Image(systemName: exercise.kind.symbolName)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 32, height: 32)
                .background(Circle().fill(Theme.surfaceElevated))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Measured by \(exercise.kind.label)")
    }
}
