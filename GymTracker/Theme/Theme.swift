import SwiftUI

enum Theme {
    // Warm off-black canvas — "editorial / premium" direction.
    static let background = Color(hex: "#0E0C0A")
    static let surface = Color(hex: "#1B1815")
    static let surfaceElevated = Color(hex: "#24201B")
    static let stroke = Color.white.opacity(0.07)
    static let strokeStrong = Color.white.opacity(0.13)

    static let textPrimary = Color(hex: "#F6F1E7")        // warm white
    // Opacities raised toward WCAG AA on the #0E0C0A canvas (was 0.62 / 0.38).
    static let textSecondary = Color(hex: "#F6F1E7").opacity(0.72)
    static let textTertiary = Color(hex: "#F6F1E7").opacity(0.55)

    /// Brand accent — warm gold. Used for highlights, selection, primary CTAs.
    static let accent = Color(hex: "#E8B04B")
    static let accentSoft = Color(hex: "#E8B04B").opacity(0.16)
    /// Positive / progress.
    static let success = Color(hex: "#5BBF8A")
    /// Destructive / regression. Kept red even though accent is now gold.
    static let danger = Color(hex: "#FF5A52")

    static let cardRadius: CGFloat = 18
    static let chipRadius: CGFloat = 12

    /// Consistent spacing scale — prefer these over scattered magic numbers.
    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 24
    }

    /// Consistent corner-radius scale.
    enum Radius {
        static let sm: CGFloat = 8
        static let chip: CGFloat = 12
        static let button: CGFloat = 14
        static let card: CGFloat = 18
        static let hero: CGFloat = 26
    }

    /// Curated swatches for category colors.
    static let categoryPalette: [String] = [
        "#E8B04B", "#E8894B", "#D9603C", "#5BBF8A",
        "#5FB0C9", "#5A7FC9", "#7E6CD0", "#B26AD0",
        "#D0567E", "#A0703C", "#9A958C", "#6FB85E"
    ]

    static let backgroundGradient = LinearGradient(
        colors: [Color(hex: "#0E0C0A"), Color(hex: "#0A0807")],
        startPoint: .top,
        endPoint: .bottom
    )

    /// Serif display font for *static* hero numerals (streak, best, PR).
    /// Avoid for live-updating digits — serif numerals jitter in width.
    static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}

/// Full-screen warm background with a single static gold glow at the top.
/// Static gradient only — no blur — so screens that scroll stay smooth.
struct GymBackground: View {
    var body: some View {
        ZStack {
            Theme.backgroundGradient
            RadialGradient(
                colors: [Theme.accent.opacity(0.10), .clear],
                center: .init(x: 0.5, y: 0.0),
                startRadius: 0,
                endRadius: 420
            )
        }
        .ignoresSafeArea()
    }
}

extension View {
    /// Apply the app's gym-aesthetic background.
    func gymBackground() -> some View {
        background(GymBackground())
    }
}
