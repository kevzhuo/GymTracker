import SwiftUI
import Charts

struct ExerciseChart: View {
    struct Point: Identifiable {
        let id = UUID()
        let date: Date
        let maxWeight: Double
    }

    let points: [Point]
    let accent: Color
    /// Display unit. `Point.maxWeight` stays canonical (pounds); we convert at the
    /// plotting boundary so the Y-axis matches the unit-formatted numbers around it.
    var unit: WeightUnit = .lb

    var body: some View {
        Chart(points) { p in
            let value = unit.fromPounds(p.maxWeight)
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
