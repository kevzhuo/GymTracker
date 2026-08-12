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

enum HeatmapCalendar {
    /// Build a (column = week, row = weekday) grid covering ~52 weeks ending today.
    /// Returns an array of weeks, each containing 7 day-start dates (Sunday-first).
    /// Days beyond `today` in the final column are still emitted so the grid is square;
    /// callers should treat those as "future".
    static func trailingYearGrid(today: Date = .now, weeks: Int = 53) -> [[Date]] {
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
        var grid: [[Date]] = []
        grid.reserveCapacity(weeks)
        for w in 0..<weeks {
            var week: [Date] = []
            week.reserveCapacity(7)
            for d in 0..<7 {
                let offset = w * 7 + d
                if let date = cal.date(byAdding: .day, value: offset, to: firstSunday) {
                    week.append(date)
                }
            }
            grid.append(week)
        }
        return grid
    }

    /// For each column index in the grid, return the month label (e.g. "Jan") if a new
    /// month begins in that column's first row, otherwise nil.
    static func monthLabels(for grid: [[Date]]) -> [String?] {
        let formatter = DateFormatter()
        formatter.dateFormat = "LLL"
        var labels: [String?] = []
        var lastMonth: Int = -1
        let cal = Calendar.current
        for week in grid {
            guard let first = week.first else { labels.append(nil); continue }
            let m = cal.component(.month, from: first)
            if m != lastMonth {
                labels.append(formatter.string(from: first))
                lastMonth = m
            } else {
                labels.append(nil)
            }
        }
        return labels
    }
}
