import Foundation

extension Date {
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }

    func adding(days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: self) ?? self
    }

    func isSameDay(as other: Date) -> Bool {
        Calendar.current.isDate(self, inSameDayAs: other)
    }
}

/// How far back the Home heatmap looks. The column count is an implementation
/// detail of the case — views label the *period*, so the label and the grid can't
/// drift apart the way the old hardcoded "Last 52 weeks" text did.
///
/// Capped at a year: the grid is built eagerly (not lazily), so 53 columns is the
/// most cells the view has ever rendered and nothing here can exceed that.
enum HeatmapRange: String, CaseIterable, Identifiable {
    case threeMonths, sixMonths, year

    var id: String { rawValue }

    var weeks: Int {
        switch self {
        case .threeMonths: return 13
        case .sixMonths: return 26
        case .year: return 53
        }
    }

    /// Compact label for the selector chips.
    var chipLabel: String {
        switch self {
        case .threeMonths: return "3M"
        case .sixMonths: return "6M"
        case .year: return "1Y"
        }
    }

    /// Spoken/written form — VoiceOver and the summary line.
    var longLabel: String {
        switch self {
        case .threeMonths: return "3 months"
        case .sixMonths: return "6 months"
        case .year: return "year"
        }
    }
}

/// One column of the heatmap. Identified by its start date rather than by position
/// so column identity survives a change in the number of columns — otherwise the
/// scroll target and the cell diffing both point at the wrong dates when the range
/// changes.
struct HeatmapWeek: Identifiable {
    let start: Date
    let days: [Date]
    var id: Date { start }
}

enum HeatmapCalendar {
    /// Build a (column = week, row = weekday) grid covering `weeks` weeks ending today.
    /// Returns an array of weeks, each containing 7 day-start dates (Sunday-first).
    /// Days beyond `today` in the final column are still emitted so the grid is square;
    /// callers should treat those as "future".
    static func trailingGrid(today: Date = .now, weeks: Int) -> [HeatmapWeek] {
        let cal = Calendar.current
        let startOfToday = cal.startOfDay(for: today)
        // Find the most recent Saturday (end of current week) so the rightmost column
        // contains the current week with today inside it.
        let weekday = cal.component(.weekday, from: startOfToday) // 1=Sun ... 7=Sat
        let daysUntilSat = 7 - weekday
        guard let endOfThisWeek = cal.date(byAdding: .day, value: daysUntilSat, to: startOfToday) else {
            return []
        }
        // Start = endOfThisWeek - (weeks * 7 - 1) days, then walk forward emitting Sun..Sat columns.
        guard let firstSunday = cal.date(byAdding: .day, value: -(weeks * 7 - 1), to: endOfThisWeek) else {
            return []
        }
        var grid: [HeatmapWeek] = []
        grid.reserveCapacity(weeks)
        for w in 0..<weeks {
            var days: [Date] = []
            days.reserveCapacity(7)
            for d in 0..<7 {
                let offset = w * 7 + d
                if let date = cal.date(byAdding: .day, value: offset, to: firstSunday) {
                    days.append(date)
                }
            }
            guard let start = days.first else { continue }
            grid.append(HeatmapWeek(start: start, days: days))
        }
        return grid
    }

    /// For each column index in the grid, return the month label (e.g. "Jan") if a new
    /// month begins in that column's first row, otherwise nil.
    static func monthLabels(for grid: [HeatmapWeek]) -> [String?] {
        let formatter = DateFormatter()
        formatter.dateFormat = "LLL"
        var labels: [String?] = []
        var lastMonth: Int = -1
        let cal = Calendar.current
        for week in grid {
            let m = cal.component(.month, from: week.start)
            if m != lastMonth {
                labels.append(formatter.string(from: week.start))
                lastMonth = m
            } else {
                labels.append(nil)
            }
        }
        return labels
    }

    /// Consecutive days ending at `from`, walking backwards through `days`.
    /// Shared by Home's live streak and the heatmap's best-in-range streak so the
    /// two can't drift apart.
    static func streak(in days: Set<Date>, endingAt from: Date) -> Int {
        var cursor = from.startOfDay
        var count = 0
        while days.contains(cursor) {
            count += 1
            cursor = cursor.adding(days: -1)
        }
        return count
    }

    /// Longest run of consecutive days in `days`. Only runs *ending* on a day whose
    /// successor is absent are measured, so each run is walked once.
    static func longestStreak(in days: Set<Date>) -> Int {
        var best = 0
        for day in days where !days.contains(day.adding(days: 1)) {
            best = max(best, streak(in: days, endingAt: day))
        }
        return best
    }
}
