import SwiftUI
import SwiftData

struct HeatmapView: View {
    let workouts: [Workout]
    var onDayTap: (Date, [Workout]) -> Void
    /// Long-press on a past day — lets the user log a session they forgot.
    var onLogDay: ((Date) -> Void)? = nil

    // Larger cells than a classic GitHub graph: this heatmap already scrolls
    // horizontally, so there's no reason to cram a full year into one screen.
    // Comfortable touch targets matter more than density here.
    private let cellSize: CGFloat = 30
    private let cellGap: CGFloat = 5
    private let weeksToShow: Int = 53

    private var grid: [[Date]] {
        HeatmapCalendar.trailingYearGrid(weeks: weeksToShow)
    }

    private var workoutsByDay: [Date: [Workout]] {
        Dictionary(grouping: workouts, by: { $0.date.startOfDay })
    }

    private var monthLabels: [String?] {
        HeatmapCalendar.monthLabels(for: grid)
    }

    private let weekdayLabels = ["Mon", "Wed", "Fri"]
    private let weekdayLabelIndexes = [1, 3, 5] // rows in Sun-first weeks

    var body: some View {
        let today = Date().startOfDay
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 6) {
                    weekdayColumn
                    VStack(alignment: .leading, spacing: 4) {
                        monthRow
                        // Spacing is folded into each cell's padding so the gaps
                        // between cells are also tappable — no dead zones.
                        HStack(spacing: 0) {
                            ForEach(Array(grid.enumerated()), id: \.offset) { colIdx, week in
                                VStack(spacing: 0) {
                                    ForEach(Array(week.enumerated()), id: \.offset) { _, day in
                                        let isFuture = day > today
                                        let isToday = day.isSameDay(as: today)
                                        let dayWorkouts = workoutsByDay[day] ?? []
                                        HeatmapDayCell(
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
                                }
                                .id(colIdx)
                            }
                        }
                    }
                }
                .padding(.vertical, 4)
            }
            .onAppear {
                DispatchQueue.main.async {
                    proxy.scrollTo(grid.count - 1, anchor: .trailing)
                }
            }
        }
    }

    private var monthRow: some View {
        let columnPitch = cellSize + cellGap
        let gridWidth = CGFloat(grid.count) * columnPitch - cellGap
        return ZStack(alignment: .topLeading) {
            ForEach(Array(monthLabels.enumerated()), id: \.offset) { idx, label in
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
}
