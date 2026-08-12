import SwiftUI
import Charts

struct ExerciseChart: View {
    struct Point: Identifiable {
        let id = UUID()
        let date: Date
        /// Best value that session, in the exercise kind's stored units:
        /// pounds, reps, or seconds.
        let value: Double
    }

    let points: [Point]
    let accent: Color
    /// Converts a stored value into the number to plot. Supplied by the caller
    /// because only it knows the exercise kind — weights need converting to the
    /// display unit, reps and seconds are plotted as-is.
    var formatValue: (Double) -> Double = { $0 }

    var body: some View {
        Chart(points) { p in
            let value = formatValue(p.value)
            AreaMark(
                x: .value("Date", p.date),
                y: .value("Max", value)
            )
            .foregroundStyle(
                LinearGradient(
                    colors: [accent.opacity(0.4), accent.opacity(0.0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .interpolationMethod(.monotone)

            LineMark(
                x: .value("Date", p.date),
                y: .value("Max", value)
            )
            .foregroundStyle(accent)
            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
            .interpolationMethod(.monotone)

            PointMark(
                x: .value("Date", p.date),
                y: .value("Max", value)
            )
            .foregroundStyle(accent)
            .symbolSize(60)
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { value in
                AxisGridLine().foregroundStyle(Color.white.opacity(0.06))
                AxisValueLabel()
                    .foregroundStyle(Theme.textTertiary)
                    .font(.caption2)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 5)) { value in
                AxisGridLine().foregroundStyle(Color.white.opacity(0.06))
                AxisValueLabel()
                    .foregroundStyle(Theme.textTertiary)
                    .font(.caption2)
            }
        }
        .frame(height: 240)
    }
}
