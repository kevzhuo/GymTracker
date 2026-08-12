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

    /// Total load moved, in pounds.
    ///
    /// Needs the user's body weight because bodyweight exercises move it:
    /// a set of 10 pull-ups is 10 × (bodyweight + any added plate). Pass 0 when
    /// it isn't known — bodyweight exercises then contribute nothing rather than
    /// silently inventing a number, and callers can prompt for it (see
    /// `includesUncountedBodyweight`). Duration exercises never contribute.
    func totalVolume(bodyWeight: Double) -> Double {
        exercises.reduce(0.0) { acc, ex in
            switch ex.kind {
            case .weighted:
                return acc + ex.sets.reduce(0.0) { $0 + (Double($1.reps) * $1.weight) }
            case .bodyweight:
                guard bodyWeight > 0 else { return acc }
                return acc + ex.sets.reduce(0.0) {
                    $0 + (Double($1.reps) * max(0, bodyWeight + $1.weight))
                }
            case .duration:
                return acc
            }
        }
    }

    /// True when this workout has bodyweight sets that `totalVolume` is skipping
    /// because no body weight has been set. Drives the hint in workout detail.
    func includesUncountedBodyweight(bodyWeight: Double) -> Bool {
        bodyWeight <= 0 && exercises.contains { $0.kind == .bodyweight && !$0.sets.isEmpty }
    }
}
