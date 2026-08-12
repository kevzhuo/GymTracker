import SwiftUI

struct EmojiField: View {
    @Binding var emoji: String
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.surfaceElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(focused ? Theme.accent : Theme.strokeStrong, lineWidth: 1)
                )

            TextField("", text: $emoji)
                .focused($focused)
                .multilineTextAlignment(.center)
                .font(.system(size: 36))
                .frame(width: 72, height: 72)
                .onChange(of: emoji) { _, newValue in
                    // Keep only a single grapheme.
                    if let first = newValue.first {
                        let s = String(first)
                        if s != emoji { emoji = s }
                    } else {
                        emoji = ""
                    }
                }
        }
        .frame(width: 72, height: 72)
        .onTapGesture { focused = true }
    }
}
