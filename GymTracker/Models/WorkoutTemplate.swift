import Foundation
import SwiftData

@Model
final class WorkoutTemplate {
    // No `.unique` (CloudKit); inline defaults on every non-optional attribute.
    var id: UUID = UUID()
    var name: String = ""
    var createdAt: Date = Date.now
    var category: WorkoutCategory?

    // Optional for CloudKit; `exercises` accessor keeps the non-optional API.
    // (Inverse of `category` lives on WorkoutCategory.templatesStore.)
    @Relationship(deleteRule: .cascade, inverse: \TemplateExercise.template)
    var exercisesStore: [TemplateExercise]?

    var exercises: [TemplateExercise] {
        get { exercisesStore ?? [] }
        set { exercisesStore = newValue }
    }

    init(
        id: UUID = UUID(),
        name: String,
        createdAt: Date = .now,
        category: WorkoutCategory? = nil
    ) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.category = category
    }

    var sortedExercises: [TemplateExercise] {
        exercises.sorted { $0.order < $1.order }
    }
}
