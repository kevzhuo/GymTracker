import Foundation
import SwiftData

@Model
final class Exercise {
    // No `.unique` (CloudKit); inline defaults on every non-optional attribute.
    var id: UUID = UUID()
    var name: String = ""
    var order: Int = 0

    /// `ExerciseKind.rawValue`. Stored as a string because SwiftData/CloudKit
    /// only persists primitives; read it through `kind`. Defaults to `weighted`
    /// so exercises already on disk migrate unchanged.
    var kindRaw: String = ExerciseKind.weighted.rawValue

    var workout: Workout?

    var kind: ExerciseKind {
        get { ExerciseKind(rawValue: kindRaw) ?? .weighted }
        set { kindRaw = newValue.rawValue }
    }

    // Optional for CloudKit; `sets` accessor keeps the non-optional API.
    @Relationship(deleteRule: .cascade, inverse: \ExerciseSet.exercise)
    var setsStore: [ExerciseSet]?

    var sets: [ExerciseSet] {
        get { setsStore ?? [] }
        set { setsStore = newValue }
    }

    init(
        id: UUID = UUID(),
        name: String,
        order: Int = 0,
        kind: ExerciseKind = .weighted,
        workout: Workout? = nil
    ) {
        self.id = id
        self.name = name
        self.order = order
        self.kindRaw = kind.rawValue
        self.workout = workout
    }

    var maxWeight: Double {
        sets.map(\.weight).max() ?? 0
    }

    /// Best value across this exercise's sets, in whatever unit its kind
    /// measures: heaviest weight, most reps, or longest hold.
    var bestMetric: Double {
        sets.map { $0.metricValue(for: kind) }.max() ?? 0
    }

    /// Formatted `bestMetric`, e.g. "135 lb", "12 reps", "1:30".
    func formattedBest(unit: WeightUnit) -> String {
        formatMetric(bestMetric, unit: unit)
    }

    /// Render a value produced by `metricValue(for:)` in this exercise's units.
    func formatMetric(_ value: Double, unit: WeightUnit) -> String {
        switch kind {
        case .weighted: return unit.formatted(value)
        case .bodyweight:
            let reps = Int(value)
            return "\(reps) \(reps == 1 ? "rep" : "reps")"
        case .duration: return formatSeconds(Int(value))
        }
    }

    var sortedSets: [ExerciseSet] {
        sets.sorted { $0.order < $1.order }
    }
}

/// Use one point per day, even when two backdated sessions share a timestamp.
/// Count each workout once, including when an exercise appears twice in it.
struct ExerciseProgress {
    struct Point: Identifiable {
        let date: Date
        let value: Double
        var id: Date { date }
    }

    let points: [Point]
    let kind: ExerciseKind
    let sessionCount: Int

    init(entries: [Exercise]) {
        let logged = entries.filter { $0.workout?.isFinished == true }
        let latestKind = logged.max {
            ($0.workout?.date ?? .distantPast) < ($1.workout?.date ?? .distantPast)
        }?.kind ?? .weighted
        kind = latestKind
        var sessions = Set<UUID>()
        var bestByDay: [Date: Double] = [:]
        for exercise in logged where exercise.kind == latestKind {
            guard let workout = exercise.workout else { continue }
            sessions.insert(workout.id)
            let day = workout.date.startOfDay
            bestByDay[day] = max(bestByDay[day] ?? 0, exercise.bestMetric)
        }
        sessionCount = sessions.count
        points = bestByDay.map { Point(date: $0.key, value: $0.value) }
            .sorted { $0.date < $1.date }
    }
}
