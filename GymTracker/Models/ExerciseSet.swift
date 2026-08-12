import Foundation
import SwiftData

@Model
final class ExerciseSet {
    // No `.unique` — CloudKit doesn't support unique constraints. All non-optional
    // attributes have inline defaults so the store is CloudKit-compatible.
    var id: UUID = UUID()
    var reps: Int = 0
    var weight: Double = 0
    var order: Int = 0

    /// Seconds held, for `ExerciseKind.duration` exercises. Unused otherwise.
    var seconds: Int = 0

    /// Whether the user actually performed this set.
    ///
    /// The **storage** default is `true` so sets already on disk migrate as
    /// completed — anything else would let `finishWorkout()`'s pruning delete
    /// real history. The **init** default is `false`, because every set created
    /// during a live session starts unperformed. Call sites that reconstruct a
    /// finished set (undo, Repeat) must pass `isDone: true` explicitly.
    var isDone: Bool = true

    var exercise: Exercise?

    init(
        id: UUID = UUID(),
        reps: Int = 0,
        weight: Double = 0,
        order: Int = 0,
        seconds: Int = 0,
        isDone: Bool = false,
        exercise: Exercise? = nil
    ) {
        self.id = id
        self.reps = reps
        self.weight = weight
        self.order = order
        self.seconds = seconds
        self.isDone = isDone
        self.exercise = exercise
    }

    /// The value this set contributes to "best ever" comparisons, in the units
    /// that matter for its exercise kind.
    func metricValue(for kind: ExerciseKind) -> Double {
        switch kind {
        case .weighted: return weight
        case .bodyweight: return Double(reps)
        case .duration: return Double(seconds)
        }
    }

    /// True when the user has entered something meaningful for this kind.
    func hasData(for kind: ExerciseKind) -> Bool {
        switch kind {
        case .weighted: return weight > 0
        case .bodyweight: return reps > 0
        case .duration: return seconds > 0
        }
    }
}
