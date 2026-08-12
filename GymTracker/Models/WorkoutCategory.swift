import Foundation
import SwiftData

@Model
final class WorkoutCategory {
    // No `.unique` (CloudKit); inline defaults on every non-optional attribute.
    var id: UUID = UUID()
    var name: String = ""
    var emoji: String = ""
    var colorHex: String = ""
    var createdAt: Date = Date.now

    // Optional for CloudKit; `workouts` accessor keeps the non-optional API.
    @Relationship(deleteRule: .nullify, inverse: \Workout.category)
    var workoutsStore: [Workout]?

    var workouts: [Workout] {
        get { workoutsStore ?? [] }
        set { workoutsStore = newValue }
    }

    // Inverse for `WorkoutTemplate.category` (CloudKit requires every relationship
    // to have an inverse). Not otherwise used by the app.
    @Relationship(deleteRule: .nullify, inverse: \WorkoutTemplate.category)
    var templatesStore: [WorkoutTemplate]?

    init(
        id: UUID = UUID(),
        name: String,
        emoji: String,
        colorHex: String,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.emoji = emoji
        self.colorHex = colorHex
        self.createdAt = createdAt
    }
}
