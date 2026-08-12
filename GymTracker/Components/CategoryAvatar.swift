import SwiftUI

/// The tinted emoji badge used in every category/workout/template row. Replaces
/// the ~8 ad-hoc copies that drifted on size (44/48/52/56) and tint (0.18/0.22).
/// Decorative — hidden from VoiceOver, since an adjacent name label carries the
/// meaning.
struct CategoryAvatar: View {
    let emoji: String
    let colorHex: String
    var size: CGFloat = 48
    var shape: AvatarShape = .circle

    enum AvatarShape { case circle, roundedRect }

    var body: some View {
        ZStack {
            let fill = Color(hex: colorHex).opacity(0.20)
            switch shape {
            case .circle:
                Circle().fill(fill).frame(width: size, height: size)
            case .roundedRect:
                RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
                    .fill(fill)
                    .frame(width: size, height: size)
            }
            Text(emoji.isEmpty ? "?" : emoji)
                .font(.system(size: size * 0.5))
        }
        .accessibilityHidden(true)
    }
}
