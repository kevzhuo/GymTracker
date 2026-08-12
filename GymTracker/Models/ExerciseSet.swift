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
    var exercise: Exercise?

    init(
        id: UUID = UUID(),
        reps: Int = 0,
        weight: Double = 0,
        order: Int = 0,
        exercise: Exercise? = nil
    ) {
        self.id = id
        self.reps = reps
        self.weight = weight
        self.order = order
        self.exercise = exercise
    }
}
