import SwiftUI

struct DayDetailSheet: View {
    let date: Date
    let workouts: [Workout]
    var onSelectWorkout: (Workout) -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(date.formatted(.dateTime.weekday(.wide).month(.wide).day().year()))
                            .font(.title2.bold())
                            .foregroundStyle(Theme.textPrimary)

                        if workouts.isEmpty {
                            EmptyStateView(
                                icon: "moon.zzz",
                                title: "Rest day",
                                message: "No workouts logged on this day."
                            )
                        } else {
                            ForEach(workouts.sorted(by: { $0.date > $1.date })) { workout in
                                Button {
                                    onSelectWorkout(workout)
                                } label: {
                                    workoutRow(workout)
                                }
                                .buttonStyle(.pressable)
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Theme.background)
    }

    @ViewBuilder
    private func workoutRow(_ workout: Workout) -> some View {
        GTCard {
            HStack(spacing: 14) {
                CategoryAvatar(
                    emoji: workout.category?.emoji ?? "🏋️",
                    colorHex: workout.category?.colorHex ?? "#E8B04B",
                    size: 48
                )
                VStack(alignment: .leading, spacing: 4) {
                    Text(workout.category?.name ?? "Workout")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text("\(workout.exercises.count) exercises · \(workout.totalSets) sets")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
                Text(workout.date.formatted(date: .omitted, time: .shortened))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Theme.textTertiary)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
    }
}
