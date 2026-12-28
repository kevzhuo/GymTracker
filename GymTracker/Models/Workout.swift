import Foundation
import SwiftData

@Model
final class Workout {
    // No `.unique` (CloudKit); inline defaults on every non-optional attribute.
    var id: UUID = UUID()
    var date: Date = Date.now
    var notes: String = ""

    /// Whether the session has been finished and saved.
    ///
    /// The **storage** default is `true` so workouts already on disk migrate as
    /// finished and keep appearing in History, the heatmap and the streak. The
    /// **init** default is also `true`; only `WorkoutFactory` — which creates
    /// live sessions — passes `false`. Unfinished workouts are filtered out of
    /// every aggregate and surface in the Home resume banner instead.
    var isFinished: Bool = true

    var category: WorkoutCategory?

    // CloudKit requires to-many relationships to be optional. We persist the
    // optional and expose a non-optional `exercises` accessor so the rest of the
    // app is unchanged.
    @Relationship(deleteRule: .cascade, inverse: \Exercise.workout)
    var exercisesStore: [Exercise]?

    var exercises: [Exercise] {
        get { exercisesStore ?? [] }
        set { exercisesStore = newValue }
    }

    init(
        id: UUID = UUID(),
        date: Date = .now,
        notes: String = "",
        isFinished: Bool = true,
        category: WorkoutCategory? = nil
    ) {
        self.id = id
        self.date = date
        self.notes = notes
        self.isFinished = isFinished
        self.category = category
    }

    var totalSets: Int {
        exercises.reduce(0) { $0 + $1.sets.count }
    }

    var completedSets: Int {
        exercises.reduce(0) { total, exercise in
            total + exercise.sets.filter(\.isDone).count
        }
    }

    /// Unchecked template rows are skipped. A checked row with a missing
    /// measurement needs attention instead of silently losing the user's input.
    var finishIssue: String? {
        guard completedSets > 0 else { return "Complete at least one set before finishing." }
        for exercise in exercises.sorted(by: { $0.order < $1.order }) {
            for (index, set) in exercise.sortedSets.enumerated() where set.isDone {
                let missing: String
                switch exercise.kind {
                case .duration where set.seconds <= 0: missing = "a duration"
                case .weighted where set.reps <= 0, .bodyweight where set.reps <= 0: missing = "reps"
                default: continue
                }
                return "Enter \(missing) for \(exercise.name), set \(index + 1), or uncheck it to skip it."
            }
        }
        return nil
    }

    /// Total load moved, in pounds.
    ///
    /// Needs the user's body weight because bodyweight exercises move it:
    /// a set of 10 pull-ups is 10 × (bodyweight + any added plate). Pass 0 when
    /// it isn't known — bodyweight exercises then contribute nothing rather than
    /// silently inventing a number, and callers can prompt for it (see
    /// `includesUncountedBodyweight`). Duration exercises never contribute.
    func totalVolume(bodyWeight: Double, completedOnly: Bool = false) -> Double {
        exercises.reduce(0.0) { total, exercise in
            let base: Double
            switch exercise.kind {
            case .weighted: base = 0
            case .bodyweight where bodyWeight > 0: base = bodyWeight
            case .bodyweight, .duration: return total
            }
            return exercise.sets.reduce(total) { subtotal, set in
                guard !completedOnly || set.isDone else { return subtotal }
                return subtotal + Double(set.reps) * max(0, base + set.weight)
            }
        }
    }

    /// True when this workout has bodyweight sets that `totalVolume` is skipping
    /// because no body weight has been set. Drives the hint in workout detail.
    func includesUncountedBodyweight(bodyWeight: Double) -> Bool {
        bodyWeight <= 0 && exercises.contains { $0.kind == .bodyweight && !$0.sets.isEmpty }
    }
}
