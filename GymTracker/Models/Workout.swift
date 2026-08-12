import Foundation
import SwiftData

@Model
final class Workout {
    // No `.unique` (CloudKit); inline defaults on every non-optional attribute.
    var id: UUID = UUID()
    var date: Date = Date.now
    var notes: String = ""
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
        category: WorkoutCategory? = nil
    ) {
        self.id = id
        self.date = date
        self.notes = notes
        self.category = category
    }

    var totalSets: Int {
        exercises.reduce(0) { $0 + $1.sets.count }
    }

    var totalVolume: Double {
        exercises.reduce(0.0) { acc, ex in
            acc + ex.sets.reduce(0.0) { $0 + (Double($1.reps) * $1.weight) }
        }
    }
}
