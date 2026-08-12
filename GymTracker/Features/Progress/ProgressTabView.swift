import SwiftUI
import SwiftData

struct ProgressTabView: View {
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @AppStorage("weightUnit") private var unit: WeightUnit = .lb
    @State private var selectedName: String?
    @ScaledMetric(relativeTo: .largeTitle) private var heroNumeral: CGFloat = 34

    private var exerciseNames: [String] {
        let names = Set(exercises.map { normalize($0.name) }).sorted()
        return Array(names)
    }

    private var points: [ExerciseChart.Point] {
        guard let key = selectedName else { return [] }
        let matching = exercises.filter { normalize($0.name) == key }
        let grouped = Dictionary(grouping: matching) { ex -> Date in
            (ex.workout?.date ?? .distantPast).startOfDay
        }
        return grouped
            .map { (date, group) in
                let max = group.flatMap { $0.sets }.map(\.weight).max() ?? 0
                return ExerciseChart.Point(date: date, maxWeight: max)
            }
            .sorted { $0.date < $1.date }
    }

    private var bestEver: Double {
        points.map(\.maxWeight).max() ?? 0
    }

    private var lastValue: Double {
        points.last?.maxWeight ?? 0
    }

    private var firstValue: Double {
        points.first?.maxWeight ?? 0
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
                            if let _ = selectedName {
                                chartCard
                                statsRow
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

    private var chartCard: some View {
        GTCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Max weight")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.textTertiary)
                        Text(unit.formatted(lastValue))
                            .font(Theme.display(heroNumeral, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .minimumScaleFactor(0.7)
                            .lineLimit(1)
                    }
                    Spacer()
                    deltaPill
                }

                if points.count >= 2 {
                    ExerciseChart(points: points, accent: Theme.accent, unit: unit)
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

    private var statsRow: some View {
        HStack(spacing: 12) {
            StatTile(title: "Best", value: unit.formatted(bestEver), icon: "trophy.fill")
            StatTile(title: "Sessions", value: "\(points.count)", icon: "calendar")
            StatTile(title: "From start", value: deltaText, icon: "arrow.up.right")
        }
    }

    private var deltaPill: some View {
        let delta = lastValue - firstValue
        let isUp = delta >= 0
        let color = isUp ? Theme.success : Theme.danger
        return HStack(spacing: 4) {
            Image(systemName: isUp ? "arrow.up.right" : "arrow.down.right")
                .font(.caption.weight(.heavy))
            Text(unit.formatted(abs(delta)))
                .font(.subheadline.monospacedDigit().weight(.semibold))
        }
        .foregroundStyle(color)
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background(Capsule().fill(color.opacity(0.16)))
    }

    private var deltaText: String {
        let delta = lastValue - firstValue
        let sign = delta >= 0 ? "+" : "−"
        return "\(sign)\(unit.formatted(abs(delta)))"
    }

    private func normalize(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespaces).lowercased()
    }
}
