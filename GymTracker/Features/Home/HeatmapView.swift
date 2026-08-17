import SwiftUI
import SwiftData

struct HeatmapView: View {
    let workouts: [Workout]
    /// Number of columns to draw. Owned by `HomeView` so the grid and the range
    /// label always derive from the same value.
    let weeks: Int
    /// "Now", passed in rather than read from `Date()` here, so the grid, the
    /// streak and the today-border all roll over together at midnight.
    let today: Date
    /// Written form of the selected range ("3 months") for the summary line.
    let rangeLabel: String
    var onDayTap: (Date, [Workout]) -> Void
    /// Long-press on a past day — lets the user log a session they forgot.
    var onLogDay: ((Date) -> Void)? = nil

    // Larger cells than a classic GitHub graph: this heatmap already scrolls
    // horizontally, so there's no reason to cram a full year into one screen.
    // Comfortable touch targets matter more than density here.
    private let cellSize: CGFloat = 30
    private let cellGap: CGFloat = 5

    private var grid: [HeatmapWeek] {
        HeatmapCalendar.trailingGrid(today: today, weeks: weeks)
    }

    private var workoutsByDay: [Date: [Workout]] {
        Dictionary(grouping: workouts, by: { $0.date.startOfDay })
    }

    private let weekdayLabels = ["Mon", "Wed", "Fri"]
    private let weekdayLabelIndexes = [1, 3, 5] // rows in Sun-first weeks

    var body: some View {
        // Built once per render and threaded through, rather than recomputed by
        // each subview off the computed properties above.
        let columns = grid
        let byDay = workoutsByDay
        let summary = RangeSummary(grid: columns, workoutsByDay: byDay, today: today)
        VStack(alignment: .leading, spacing: 12) {
            calendar(grid: columns, byDay: byDay)
            legend(summary.legend)
            summaryLine(summary)
        }
    }

    private func calendar(grid: [HeatmapWeek], byDay: [Date: [Workout]]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 6) {
                weekdayColumn
                VStack(alignment: .leading, spacing: 4) {
                    monthRow(grid: grid)
                    // Spacing is folded into each cell's padding so the gaps
                    // between cells are also tappable — no dead zones.
                    HStack(spacing: 0) {
                        ForEach(grid) { week in
                            VStack(spacing: 0) {
                                ForEach(week.days, id: \.self) { day in
                                    cell(day: day, workouts: byDay[day] ?? [])
                                }
                            }
                        }
                    }
                }
            }
            .padding(.vertical, 4)
        }
        // The current week is the interesting end, so open there.
        .defaultScrollAnchor(.trailing)
        // Changing the range rebuilds the scroll view, which re-applies the anchor
        // above. A `scrollTo` after the range change instead races the layout pass:
        // it lands correctly when the grid shrinks (the offset is clamped anyway)
        // and silently does nothing when it grows, stranding the viewport months back.
        .id(weeks)
    }

    private func cell(day: Date, workouts dayWorkouts: [Workout]) -> some View {
        let isFuture = day > today
        let isToday = day.isSameDay(as: today)
        return HeatmapDayCell(
            date: day,
            workouts: dayWorkouts,
            isFuture: isFuture,
            isToday: isToday,
            size: cellSize
        )
        .padding(cellGap / 2)
        .contentShape(Rectangle())
        .onTapGesture {
            guard !isFuture else { return }
            Haptics.selection()
            onDayTap(day, dayWorkouts)
        }
        .contextMenu {
            if !isFuture, let onLogDay {
                Button {
                    onLogDay(day)
                } label: {
                    Label(
                        isToday ? "Log a workout"
                                : "Log a workout on \(day.formatted(.dateTime.month(.abbreviated).day()))",
                        systemImage: "plus.circle"
                    )
                }
            }
        }
    }

    private func monthRow(grid: [HeatmapWeek]) -> some View {
        let columnPitch = cellSize + cellGap
        let gridWidth = CGFloat(grid.count) * columnPitch - cellGap
        let labels = HeatmapCalendar.monthLabels(for: grid)
        return ZStack(alignment: .topLeading) {
            ForEach(Array(labels.enumerated()), id: \.offset) { idx, label in
                if let label {
                    Text(label)
                        .font(.system(.caption2, design: .monospaced).weight(.medium))
                        .foregroundStyle(Theme.textTertiary)
                        .fixedSize()
                        .offset(x: CGFloat(idx) * columnPitch)
                }
            }
        }
        .frame(width: gridWidth, height: 12, alignment: .topLeading)
    }

    private var weekdayColumn: some View {
        VStack(spacing: cellGap) {
            // Spacer aligning with month row
            Color.clear.frame(height: 12)
            ForEach(0..<7, id: \.self) { row in
                Group {
                    if let labelIdx = weekdayLabelIndexes.firstIndex(of: row) {
                        Text(weekdayLabels[labelIdx])
                            .font(.system(.caption2, design: .monospaced).weight(.medium))
                            .foregroundStyle(Theme.textTertiary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                    } else {
                        Color.clear
                    }
                }
                .frame(width: 28, height: cellSize, alignment: .trailing)
            }
        }
    }

    /// The square colors mean "which category" — until now nothing in the UI said so.
    /// Only categories actually present in the visible range are listed, so the row
    /// stays short no matter how many categories exist.
    @ViewBuilder
    private func legend(_ entries: [LegendEntry]) -> some View {
        if !entries.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(entries) { entry in
                        HStack(spacing: 5) {
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(entry.fill)
                                .frame(width: 10, height: 10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                                        .strokeBorder(Color.white.opacity(0.06), lineWidth: 0.5)
                                )
                            Text(entry.label)
                                .font(.caption2)
                                .foregroundStyle(Theme.textTertiary)
                                .lineLimit(1)
                        }
                    }
                }
                .padding(.trailing, 4)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Legend: " + entries.map(\.label).joined(separator: ", "))
        }
    }

    private func summaryLine(_ summary: RangeSummary) -> some View {
        Text(summary.text(rangeLabel: rangeLabel))
            .font(.footnote.monospacedDigit())
            .foregroundStyle(Theme.textTertiary)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }
}

/// A single swatch in the heatmap legend. `colors` holds more than one entry only
/// for "Multiple", which is drawn as a gradient — a day's blend depends on which
/// categories it mixes, so any single flat color would be a lie for most days.
private struct LegendEntry: Identifiable {
    let id: String
    let colors: [Color]
    let label: String

    init(id: String, color: Color, label: String) {
        self.init(id: id, colors: [color], label: label)
    }

    init(id: String, colors: [Color], label: String) {
        self.id = id
        self.colors = colors
        self.label = label
    }

    var fill: AnyShapeStyle {
        colors.count > 1
            ? AnyShapeStyle(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
            : AnyShapeStyle(colors.first ?? .clear)
    }
}

/// Everything the card says about the visible window, derived in one pass over the
/// grouped workouts so the legend and the three stats don't each re-walk history.
private struct RangeSummary {
    var sessions = 0
    var activeDays = 0
    var totalDays = 0
    var bestStreak = 0
    var legend: [LegendEntry] = []

    init(grid: [HeatmapWeek], workoutsByDay: [Date: [Workout]], today: Date) {
        guard let start = grid.first?.start else { return }
        let end = today.startOfDay
        // Days in the last column that haven't happened yet aren't rest days.
        totalDays = max(1, Calendar.current.dateComponents([.day], from: start, to: end).day.map { $0 + 1 } ?? 1)

        var trainedDays: Set<Date> = []
        var counts: [UUID: (name: String, hex: String, n: Int)] = [:]
        var hasMixedDay = false
        var hasUncategorized = false

        for (day, dayWorkouts) in workoutsByDay where day >= start && day <= end {
            sessions += dayWorkouts.count
            trainedDays.insert(day)
            var categoriesToday: Set<UUID> = []
            for workout in dayWorkouts {
                guard let category = workout.category else {
                    hasUncategorized = true
                    continue
                }
                categoriesToday.insert(category.id)
                counts[category.id, default: (category.name, category.colorHex, 0)].n += 1
            }
            if categoriesToday.count > 1 { hasMixedDay = true }
        }

        activeDays = trainedDays.count
        bestStreak = HeatmapCalendar.longestStreak(in: trainedDays)

        // Most-trained category first — the legend reads as a ranking.
        legend = counts
            .sorted {
                $0.value.n == $1.value.n ? $0.value.name < $1.value.name : $0.value.n > $1.value.n
            }
            .map { LegendEntry(id: $0.key.uuidString,
                               color: Color(hex: $0.value.hex),
                               label: $0.value.name) }
        if hasUncategorized {
            legend.append(LegendEntry(id: "uncategorized",
                                      color: Theme.accent.opacity(0.7),
                                      label: "Uncategorized"))
        }
        if hasMixedDay {
            legend.append(LegendEntry(id: "mixed",
                                      colors: legend.compactMap(\.colors.first),
                                      label: "Multiple"))
        }
        if !legend.isEmpty {
            legend.append(LegendEntry(id: "rest",
                                      color: Color.white.opacity(0.06),
                                      label: "Rest"))
        }
    }

    /// e.g. "18 sessions · 20% of days · best 9-day streak"
    func text(rangeLabel: String) -> String {
        guard sessions > 0 else { return "No sessions in the last \(rangeLabel)" }
        let percent = Int((Double(activeDays) / Double(totalDays) * 100).rounded())
        // A single day across a year rounds to 0%, which reads as "nothing".
        let share = percent == 0 ? "<1" : "\(percent)"
        return "\(sessions) \(sessions == 1 ? "session" : "sessions")"
            + " · \(share)% of days"
            + " · best \(bestStreak)-day streak"
    }
}
