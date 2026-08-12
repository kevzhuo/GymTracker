import Foundation
import SwiftData

@Model
final class Exercise {
    // No `.unique` (CloudKit); inline defaults on every non-optional attribute.
    var id: UUID = UUID()
    var name: String = ""
    var order: Int = 0
    var workout: Workout?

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
        workout: Workout? = nil
    ) {
        self.id = id
        self.name = name
        self.order = order
        self.workout = workout
    }

    var maxWeight: Double {
        sets.map(\.weight).max() ?? 0
    }

    var sortedSets: [ExerciseSet] {
        sets.sorted { $0.order < $1.order }
    }
}
