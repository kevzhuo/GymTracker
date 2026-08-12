import SwiftUI
import SwiftData

struct ProgressTabView: View {
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @AppStorage("weightUnit") private var unit: WeightUnit = .lb
    @State private var selectedName: String?
    @ScaledMetric(relativeTo: .largeTitle) private var heroNumeral: CGFloat = 34

    /// Only exercises belonging to a saved workout. An in-progress session
    /// shouldn't move the chart until it's finished.
    private var loggedExercises: [Exercise] {
        exercises.filter { $0.workout?.isFinished == true }
    }

    private var exerciseNames: [String] {
        Array(Set(loggedExercises.map { normalize($0.name) })).sorted()
    }

    /// Everything the chart and stats need, computed once per render instead of
    /// regrouping the whole history separately for each statistic.
    private struct Series {
        let points: [ExerciseChart.Point]
        let kind: ExerciseKind
    }

    private var series: Series {
        guard let key = selectedName else { return Series(points: [], kind: .weighted) }
        let matching = loggedExercises.filter { normalize($0.name) == key }
        // The most recent logging wins if the exercise changed kind over time.
        let kind = matching
            .max { ($0.workout?.date ?? .distantPast) < ($1.workout?.date ?? .distantPast) }?
            .kind ?? .weighted

        let grouped = Dictionary(grouping: matching.filter { $0.kind == kind }) { ex -> Date in
            (ex.workout?.date ?? .distantPast).startOfDay
        }
        let points = grouped
            .map { (date, group) in
                ExerciseChart.Point(date: date, value: group.map(\.bestMetric).max() ?? 0)
            }
            .sorted { $0.date < $1.date }
        return Series(points: points, kind: kind)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GymBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if exerciseNames.isEmpty {
                            GTCard {
                                EmptyStateView(
                                    icon: "chart.line.uptrend.xyaxis",
                                    title: "No data yet",
                                    message: "Log a workout with exercises to start tracking progress."
                                )
                            }
                        } else {
                            picker
                            if selectedName != nil {
                                let s = series
                                chartCard(s)
                                statsRow(s)
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Progress")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                if selectedName == nil { selectedName = exerciseNames.first }
            }
            .onChange(of: exerciseNames) { _, new in
                if let s = selectedName, !new.contains(s) { selectedName = new.first }
            }
        }
    }

    private var picker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Exercise")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textTertiary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(exerciseNames, id: \.self) { name in
                        SelectableChip(label: name.capitalized, isSelected: selectedName == name) {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                selectedName = name
                            }
                        }
                    }
                }
            }
        }
    }

    private func chartCard(_ s: Series) -> some View {
        GTCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.kind.metricLabel)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.textTertiary)
                        Text(format(s.points.last?.value ?? 0, kind: s.kind))
                            .font(Theme.display(heroNumeral, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .minimumScaleFactor(0.7)
                            .lineLimit(1)
                    }
                    Spacer()
                    deltaPill(s)
                }

                if s.points.count >= 2 {
                    ExerciseChart(points: s.points, accent: Theme.accent,
                                  formatValue: { plotValue($0, kind: s.kind) })
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "waveform.path")
                            .font(.largeTitle)
                            .foregroundStyle(Theme.textTertiary)
                        Text("Log this exercise across at least two sessions to see a trend.")
                            .font(.subheadline)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 200)
                }
            }
        }
    }

    private func statsRow(_ s: Series) -> some View {
        let best = s.points.map(\.value).max() ?? 0
        return HStack(spacing: 12) {
            StatTile(title: "Best", value: format(best, kind: s.kind), icon: "trophy.fill")
            StatTile(title: "Sessions", value: "\(s.points.count)", icon: "calendar")
            StatTile(title: "From start", value: deltaText(s), icon: "arrow.up.right")
        }
    }

    private func deltaPill(_ s: Series) -> some View {
        let delta = delta(s)
        let isUp = delta >= 0
        let color = isUp ? Theme.success : Theme.danger
        return HStack(spacing: 4) {
            Image(systemName: isUp ? "arrow.up.right" : "arrow.down.right")
                .font(.caption.weight(.heavy))
            Text(format(abs(delta), kind: s.kind))
                .font(.subheadline.monospacedDigit().weight(.semibold))
        }
        .foregroundStyle(color)
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background(Capsule().fill(color.opacity(0.16)))
    }

    private func delta(_ s: Series) -> Double {
        (s.points.last?.value ?? 0) - (s.points.first?.value ?? 0)
    }

    private func deltaText(_ s: Series) -> String {
        let d = delta(s)
        return "\(d >= 0 ? "+" : "−")\(format(abs(d), kind: s.kind))"
    }

    /// Single place that turns a stored metric into display text. Weights are
    /// stored in pounds and converted here; reps and seconds are unit-agnostic.
    private func format(_ value: Double, kind: ExerciseKind) -> String {
        switch kind {
        case .weighted: return unit.formatted(value)
        case .bodyweight:
            let reps = Int(value)
            return "\(reps) \(reps == 1 ? "rep" : "reps")"
        case .duration: return formatSeconds(Int(value))
        }
    }

    /// The number the chart plots — pounds converted to the display unit, other
    /// kinds passed through unchanged.
    private func plotValue(_ value: Double, kind: ExerciseKind) -> Double {
        kind == .weighted ? unit.fromPounds(value) : value
    }

    private func normalize(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespaces).lowercased()
    }
}
