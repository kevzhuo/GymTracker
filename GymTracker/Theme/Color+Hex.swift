import SwiftUI
import UIKit

extension Color {
    init(hex: String) {
        let trimmed = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleaned = trimmed.hasPrefix("#") ? String(trimmed.dropFirst()) : trimmed
        var rgb: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&rgb)
        let r, g, b, a: Double
        switch cleaned.count {
        case 6:
            r = Double((rgb >> 16) & 0xFF) / 255.0
            g = Double((rgb >> 8) & 0xFF) / 255.0
            b = Double(rgb & 0xFF) / 255.0
            a = 1.0
        case 8:
            r = Double((rgb >> 24) & 0xFF) / 255.0
            g = Double((rgb >> 16) & 0xFF) / 255.0
            b = Double((rgb >> 8) & 0xFF) / 255.0
            a = Double(rgb & 0xFF) / 255.0
        default:
            r = 1; g = 1; b = 1; a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }

    /// Perceived luminance (0…1) via the standard Rec. 601 weighting.
    /// Used to pick legible foreground text on an arbitrary fill color.
    var luminance: CGFloat {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        return 0.299 * r + 0.587 * g + 0.114 * b
    }

    /// True when the color is light enough that dark text reads better than white.
    var isLight: Bool { luminance > 0.6 }

    /// A foreground color (near-black or warm white) that stays legible on `self`.
    var legibleForeground: Color { isLight ? Color(hex: "#241B07") : Theme.textPrimary }

    /// Average-blend a collection of colors in sRGB space.
    static func blend(_ colors: [Color]) -> Color {
        guard !colors.isEmpty else { return .gray }
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        for c in colors {
            let ui = UIColor(c)
            var cr: CGFloat = 0, cg: CGFloat = 0, cb: CGFloat = 0, ca: CGFloat = 0
            ui.getRed(&cr, green: &cg, blue: &cb, alpha: &ca)
            r += cr; g += cg; b += cb; a += ca
        }
        let n = CGFloat(colors.count)
        return Color(.sRGB, red: r / n, green: g / n, blue: b / n, opacity: a / n)
    }
}
