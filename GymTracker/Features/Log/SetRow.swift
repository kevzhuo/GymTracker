import SwiftUI

struct SetRow: View {
    /// What the same set looked like last time this exercise was performed.
    struct Prior {
        let reps: Int
        let weight: Double
        let seconds: Int
    }

    let index: Int
    @Bindable var set: ExerciseSet
    var kind: ExerciseKind = .weighted
    var lastTime: Prior?
    var unit: WeightUnit = .lb
    var onUseLast: (() -> Void)?
    var onDelete: () -> Void

    @FocusState private var focused: Field?
    enum Field { case reps, weight, minutes, seconds }

    // Weight is edited through a local text mirror rather than a binding that
    // reformats `set.weight` on every keystroke. Reformatting live strips the
    // trailing "." while typing (e.g. "62." → "62"), which made fractional
    // weights like 62.5 impossible to enter. We push parsed text into the model
    // as the user types and only re-sync the text *from* the model when the
    // field isn't focused.
    @State private var weightText: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 10) {
                completionToggle

                Text("\(index + 1)")
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 18, alignment: .leading)
                    .accessibilityHidden(true)

                switch kind {
                case .weighted, .bodyweight:
                    repsAndLoadFields
                case .duration:
                    durationFields
                }

                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "minus.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Theme.danger.opacity(0.7))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Delete set \(index + 1)")
            }
            if let lastTime {
                lastTimeHint(lastTime)
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.chip, style: .continuous)
                .fill(Theme.surfaceElevated.opacity(set.isDone ? 0.35 : 0.6))
        )
        // Completed sets recede so the next one to do is what stands out.
        .opacity(set.isDone ? 0.65 : 1)
    }

    /// Marks the set performed. Also the trigger for pruning at finish time —
    /// anything still unchecked is treated as a placeholder the user skipped.
    private var completionToggle: some View {
        Button {
            Haptics.selection()
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                set.isDone.toggle()
            }
        } label: {
            Image(systemName: set.isDone ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 22))
                .foregroundStyle(set.isDone ? Theme.success : Theme.textTertiary)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Set \(index + 1)")
        .accessibilityValue(set.isDone ? "Completed" : "Not completed")
        .accessibilityAddTraits(set.isDone ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint("Double tap to mark this set \(set.isDone ? "incomplete" : "complete")")
    }

    @ViewBuilder
    private var repsAndLoadFields: some View {
        numericField(placeholder: "Reps", value: Binding(
            get: { set.reps == 0 ? "" : String(set.reps) },
            set: { set.reps = Int($0) ?? 0; markEdited() }
        ), field: .reps, width: 52, label: "Reps", isDecimal: false)

        Text("×")
            .font(.subheadline)
            .foregroundStyle(Theme.textTertiary)
            .accessibilityHidden(true)

        numericField(placeholder: loadPlaceholder, value: $weightText,
                     field: .weight, width: 68, label: loadLabel, isDecimal: true)
            .onChange(of: weightText) { _, new in
                set.weight = unit.toPounds(Double(new) ?? 0)
                // Only a *typed* change counts as performing the set. This fires
                // for programmatic syncs too — notably `onAppear` populating the
                // mirror from a pre-filled weight — and marking those done would
                // silently check off every carried-forward set before the user
                // touched it.
                if focused == .weight { markEdited() }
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

        Text(unit.symbol)
            .font(.caption)
            .foregroundStyle(Theme.textTertiary)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var durationFields: some View {
        numericField(placeholder: "0", value: Binding(
            get: { set.seconds == 0 ? "" : String(set.seconds / 60) },
            set: { set.seconds = (Int($0) ?? 0) * 60 + (set.seconds % 60); markEdited() }
        ), field: .minutes, width: 48, label: "Minutes", isDecimal: false)

        Text("min")
            .font(.caption)
            .foregroundStyle(Theme.textTertiary)
            .accessibilityHidden(true)

        numericField(placeholder: "00", value: Binding(
            get: { set.seconds % 60 == 0 ? "" : String(set.seconds % 60) },
            set: { set.seconds = (set.seconds / 60) * 60 + min(59, Int($0) ?? 0); markEdited() }
        ), field: .seconds, width: 48, label: "Seconds", isDecimal: false)

        Text("sec")
            .font(.caption)
            .foregroundStyle(Theme.textTertiary)
            .accessibilityHidden(true)
    }

    /// Bodyweight sets carry *added* load, so an empty field means plain
    /// bodyweight rather than a missing number.
    private var loadPlaceholder: String {
        kind == .bodyweight ? "BW" : unit.symbol
    }

    private var loadLabel: String {
        kind == .bodyweight ? "Added weight" : "Weight"
    }

    /// Typing a number *is* the completion signal. Without this, anyone who
    /// never discovers the checkbox would have their sets pruned at finish.
    private func markEdited() {
        if !set.isDone { set.isDone = true }
    }

    @ViewBuilder
    private func lastTimeHint(_ prior: Prior) -> some View {
        Button {
            onUseLast?()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.caption2)
                Text("Last: \(priorSummary(prior))")
                    .font(.caption2.monospacedDigit())
                if onUseLast != nil {
                    Text("· tap to use")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
            }
            .foregroundStyle(Theme.textTertiary)
            .padding(.leading, 56)
        }
        .buttonStyle(.plain)
        .disabled(onUseLast == nil)
        .accessibilityLabel("Last time: \(priorSummary(prior))")
        .accessibilityHint(onUseLast != nil ? "Double tap to copy into this set" : "")
    }

    private func priorSummary(_ prior: Prior) -> String {
        switch kind {
        case .weighted:
            return "\(prior.reps) × \(unit.formatted(prior.weight))"
        case .bodyweight:
            let reps = "\(prior.reps) \(prior.reps == 1 ? "rep" : "reps")"
            return prior.weight > 0 ? "\(reps) + \(unit.formatted(prior.weight))" : reps
        case .duration:
            return formatSeconds(prior.seconds)
        }
    }

    private var weightDisplay: String {
        return set.weight == 0 ? "" : unit.format(set.weight)
    }

    @ViewBuilder
    private func numericField(placeholder: String, value: Binding<String>, field: Field,
                              width: CGFloat, label: String, isDecimal: Bool) -> some View {
        TextField(placeholder, text: value)
            .keyboardType(isDecimal ? .decimalPad : .numberPad)
            .focused($focused, equals: field)
            .multilineTextAlignment(.center)
            .font(.system(.body, design: .rounded).weight(.semibold))
            .foregroundStyle(Theme.textPrimary)
            .minimumScaleFactor(0.7)
            .lineLimit(1)
            .frame(width: width)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                    .fill(Theme.surface)
            )
            .accessibilityLabel(label)
    }
}
