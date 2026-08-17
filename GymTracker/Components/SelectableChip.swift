import SwiftUI

/// Capsule filter/selector chip shared by History, Progress, and the template
/// editor. When selected it fills with `fillColor`; the foreground is chosen by
/// luminance so light/gold swatches get dark (legible) text instead of white.
struct SelectableChip: View {
    let label: String
    var fillColor: Color = Theme.accent
    let isSelected: Bool
    /// Spoken form when the visible label is abbreviated ("3M" → "Last 3 months").
    var accessibilityLabel: String? = nil
    var action: () -> Void

    var body: some View {
        Button {
            Haptics.selection()
            action()
        } label: {
            Text(label)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(isSelected ? fillColor.legibleForeground : Theme.textSecondary)
                .padding(.vertical, 8)
                .padding(.horizontal, 14)
                .background(Capsule().fill(isSelected ? fillColor : Theme.surface))
                .overlay(Capsule().strokeBorder(isSelected ? .clear : Theme.strokeStrong, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel ?? label)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}
