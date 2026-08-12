import SwiftUI

/// A personal record achieved during a session: a new best for an exercise,
/// measured in whatever unit its kind tracks (weight, reps, or seconds).
struct PRRecord: Identifiable {
    let id = UUID()
    let exercise: String
    let value: Double
    let previous: Double
    let kind: ExerciseKind

    /// Render a value in this record's units, e.g. "135 lb", "12 reps", "1:30".
    func formatted(_ value: Double, unit: WeightUnit) -> String {
        switch kind {
        case .weighted: return unit.formatted(value)
        case .bodyweight:
            let reps = Int(value)
            return "\(reps) \(reps == 1 ? "rep" : "reps")"
        case .duration: return formatSeconds(Int(value))
        }
    }
}

/// Celebratory overlay shown after finishing a workout that set one or more PRs.
/// Smooth fade + spring scale-in, gold editorial treatment, single Done action.
struct PRCelebrationView: View {
    let records: [PRRecord]
    var unit: WeightUnit = .lb
    var onDismiss: () -> Void

    @State private var appeared = false
    @ScaledMetric(relativeTo: .title) private var titleNumeral: CGFloat = 30
    @ScaledMetric(relativeTo: .title3) private var recordNumeral: CGFloat = 22

    var body: some View {
        ZStack {
            Color.black.opacity(appeared ? 0.62 : 0)
                .ignoresSafeArea()
                .onTapGesture { dismiss() }

            VStack(spacing: 22) {
                ZStack {
                    Circle()
                        .fill(Theme.accentSoft)
                        .frame(width: 96, height: 96)
                    Circle()
                        .strokeBorder(Theme.accent.opacity(0.45), lineWidth: 1)
                        .frame(width: 96, height: 96)
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 42))
                        .foregroundStyle(Theme.accent)
                        .shadow(color: Theme.accent.opacity(0.6), radius: 18, x: 0, y: 0)
                }
                .scaleEffect(appeared ? 1 : 0.5)

                VStack(spacing: 6) {
                    Text(records.count == 1 ? "NEW PERSONAL RECORD" : "\(records.count) NEW RECORDS")
                        .font(.caption.weight(.bold))
                        .tracking(2)
                        .foregroundStyle(Theme.accent)
                    Text("Personal best")
                        .font(Theme.display(titleNumeral, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                }

                VStack(spacing: 10) {
                    ForEach(records) { record in
                        recordRow(record)
                    }
                }

                Button {
                    dismiss()
                } label: {
                    Text("Nice work")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Theme.accent)
                        )
                        .foregroundStyle(Color(hex: "#241B07"))
                }
                .buttonStyle(.plain)
            }
            .padding(26)
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(Theme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(Theme.accent.opacity(0.25), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.5), radius: 30, x: 0, y: 12)
            .padding(.horizontal, 36)
            .scaleEffect(appeared ? 1 : 0.85)
            .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) {
                appeared = true
            }
        }
    }

    private func recordRow(_ record: PRRecord) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(record.exercise)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text("was \(record.formatted(record.previous, unit: unit))")
                    .font(.caption)
                    .foregroundStyle(Theme.textTertiary)
            }
            Spacer()
            Text(record.formatted(record.value, unit: unit))
                .font(Theme.display(recordNumeral, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Theme.surfaceElevated)
        )
    }

    private func dismiss() {
        withAnimation(.easeIn(duration: 0.2)) { appeared = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { onDismiss() }
    }
}
