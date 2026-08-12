import SwiftUI

struct WorkoutRowCard: View {
    let workout: Workout

    var body: some View {
        let color = workout.category.map { Color(hex: $0.colorHex) } ?? Theme.accent
        GTCard(padding: 14) {
            HStack(spacing: 14) {
                CategoryAvatar(
                    emoji: workout.category?.emoji ?? "🏋️",
                    colorHex: workout.category?.colorHex ?? "#E8B04B",
                    size: 52,
                    shape: .roundedRect
                )
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(workout.category?.name ?? "Workout")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Circle()
                            .fill(color)
                            .frame(width: 6, height: 6)
                    }
                    Text(summary)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(workout.date.formatted(.dateTime.month(.abbreviated).day()))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.textPrimary)
                    Text(workout.date.formatted(date: .omitted, time: .shortened))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.textTertiary)
                }
            }
        }
    }

    private var summary: String {
        if workout.exercises.isEmpty { return "Empty session" }
        let first = workout.exercises.sorted(by: { $0.order < $1.order }).first?.name ?? ""
        let more = workout.exercises.count - 1
        let exerciseText = more > 0 ? "\(first) +\(more)" : first
        return "\(exerciseText) · \(workout.totalSets) sets"
    }
}
