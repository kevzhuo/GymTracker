import SwiftUI

struct HeatmapDayCell: View {
    let date: Date
    let workouts: [Workout]
    let isFuture: Bool
    let isToday: Bool
    let size: CGFloat

    var fillColor: Color {
        if isFuture { return Color.white.opacity(0.02) }
        if workouts.isEmpty { return Color.white.opacity(0.06) }
        let colors = workouts.compactMap { $0.category.map { Color(hex: $0.colorHex) } }
        if colors.isEmpty { return Theme.accent.opacity(0.7) }
        if colors.count == 1 { return colors[0] }
        return Color.blend(colors)
    }

    /// Corner radius scales with the cell so larger touch-friendly cells keep the
    /// same soft-square proportion as the original 14pt design.
    private var cornerRadius: CGFloat { max(4, size * 0.24) }

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(fillColor)
            .frame(width: size, height: size)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(isToday ? Color.white.opacity(0.9) : Color.white.opacity(0.04),
                                  lineWidth: isToday ? 1.5 : 0.5)
            )
            // Make the *entire* square (including rounded corners) the hit area,
            // not just the painted fill — critical for reliable taps on a phone.
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .accessibilityElement()
            .accessibilityLabel(accessibilityText)
            .accessibilityAddTraits(isFuture ? [] : .isButton)
    }

    private var accessibilityText: String {
        let day = date.formatted(.dateTime.weekday(.wide).month(.wide).day())
        if isFuture { return day }
        let count = workouts.count
        if count == 0 { return "\(day), rest day" }
        return "\(day), \(count) \(count == 1 ? "workout" : "workouts")"
    }
}
