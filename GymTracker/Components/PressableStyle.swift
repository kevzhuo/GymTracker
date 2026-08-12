import SwiftUI

/// Adds a subtle press feedback (scale + dim) to card-like buttons that would
/// otherwise feel dead under `.buttonStyle(.plain)`. Respects Reduce Motion:
/// when enabled, the scale/animation is dropped (the dim remains, since opacity
/// isn't motion).
struct PressableStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var scale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? scale : 1))
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.7),
                       value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressableStyle {
    /// Use as `.buttonStyle(.pressable)` on card/tile/row buttons.
    static var pressable: PressableStyle { PressableStyle() }
}
