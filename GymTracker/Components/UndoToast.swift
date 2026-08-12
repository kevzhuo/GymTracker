import SwiftUI

/// A transient "X deleted · Undo" banner. Holds the message plus the closure
/// that reverses the deletion. Set the binding to a value to show it; it
/// auto-dismisses after a few seconds or when Undo is tapped.
struct UndoToast: Identifiable, Equatable {
    let id = UUID()
    let message: String
    let undo: () -> Void

    static func == (lhs: UndoToast, rhs: UndoToast) -> Bool { lhs.id == rhs.id }
}

private struct UndoToastModifier: ViewModifier {
    @Binding var toast: UndoToast?
    var bottomInset: CGFloat

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if let toast {
                HStack(spacing: 14) {
                    Text(toast.message)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Button {
                        toast.undo()
                        Haptics.selection()
                        withAnimation { self.toast = nil }
                    } label: {
                        Text("Undo")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.accent)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous)
                        .fill(Theme.surfaceElevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous)
                        .strokeBorder(Theme.strokeStrong, lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.45), radius: 18, x: 0, y: 8)
                .padding(.horizontal, 20)
                .padding(.bottom, bottomInset)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .task(id: toast.id) {
                    try? await Task.sleep(nanoseconds: 4_000_000_000)
                    withAnimation { self.toast = nil }
                }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: toast)
    }
}

extension View {
    /// Show an undo banner anchored to the bottom. `bottomInset` lifts it above
    /// other bottom-anchored UI.
    func undoToast(_ toast: Binding<UndoToast?>, bottomInset: CGFloat = 24) -> some View {
        modifier(UndoToastModifier(toast: toast, bottomInset: bottomInset))
    }
}
