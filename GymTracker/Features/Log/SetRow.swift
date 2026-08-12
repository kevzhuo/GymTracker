import SwiftUI

struct SetRow: View {
    let index: Int
    @Bindable var set: ExerciseSet
    var lastTime: (reps: Int, weight: Double)?
    var unit: WeightUnit = .lb
    var onUseLast: (() -> Void)?
    var onDelete: () -> Void

    @FocusState private var focused: Field?
    enum Field { case reps, weight }

    // Weight is edited through a local text mirror rather than a binding that
    // reformats `set.weight` on every keystroke. Reformatting live strips the
    // trailing "." while typing (e.g. "62." → "62"), which made fractional
    // weights like 62.5 impossible to enter. We push parsed text into the model
    // as the user types and only re-sync the text *from* the model when the
    // field isn't focused.
    @State private var weightText: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 12) {
                Text("\(index + 1)")
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 24, alignment: .leading)
                    .accessibilityLabel("Set \(index + 1)")

                numericField(placeholder: "Reps", value: Binding(
                    get: { set.reps == 0 ? "" : String(set.reps) },
                    set: { set.reps = Int($0) ?? 0 }
                ), field: .reps, isDecimal: false, label: "Reps")

                Text("×")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textTertiary)
                    .accessibilityHidden(true)

                numericField(placeholder: unit.symbol, value: $weightText,
                             field: .weight, isDecimal: true, label: "Weight")
                    .onChange(of: weightText) { _, new in
                        set.weight = unit.toPounds(Double(new) ?? 0)
                    }
                    .onChange(of: focused) { _, now in
                        // Leaving the weight field: collapse to a clean, formatted value.
                        if now != .weight { weightText = weightDisplay }
                    }
                    .onChange(of: set.weight) { _, _ in
                        // Programmatic changes (e.g. "Use last") while not editing.
                        if focused != .weight { weightText = weightDisplay }
                    }
                    .onAppear { weightText = weightDisplay }

                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "minus.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Theme.danger.opacity(0.7))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Delete set \(index + 1)")
            }
            if let lastTime {
                Button {
                    onUseLast?()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.caption2)
                        Text("Last: \(lastTime.reps) × \(unit.formatted(lastTime.weight))")
                            .font(.caption2.monospacedDigit())
                        if onUseLast != nil {
                            Text("· tap to use")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(Theme.accent)
                        }
                    }
                    .foregroundStyle(Theme.textTertiary)
                    .padding(.leading, 36)
                }
                .buttonStyle(.plain)
                .disabled(onUseLast == nil)
                .accessibilityLabel("Last time: \(lastTime.reps) reps at \(unit.formatted(lastTime.weight))")
                .accessibilityHint(onUseLast != nil ? "Double tap to copy into this set" : "")
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.chip, style: .continuous)
                .fill(Theme.surfaceElevated.opacity(0.6))
        )
    }

    private var weightDisplay: String {
        return set.weight == 0 ? "" : unit.format(set.weight)
    }

    @ViewBuilder
    private func numericField(placeholder: String, value: Binding<String>, field: Field, isDecimal: Bool, label: String) -> some View {
        HStack(spacing: 4) {
            TextField(placeholder, text: value)
                .keyboardType(isDecimal ? .decimalPad : .numberPad)
                .focused($focused, equals: field)
                .multilineTextAlignment(.center)
                .font(.system(.body, design: .rounded).weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                .frame(width: isDecimal ? 72 : 52)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                        .fill(Theme.surface)
                )
                .accessibilityLabel(label)
            if isDecimal {
                Text(unit.symbol)
                    .font(.caption)
                    .foregroundStyle(Theme.textTertiary)
                    .accessibilityHidden(true)
            }
        }
    }
}
