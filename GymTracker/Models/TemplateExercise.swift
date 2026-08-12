import Foundation
import SwiftData

@Model
final class TemplateExercise {
    // No `.unique` (CloudKit); inline defaults on every non-optional attribute.
    var id: UUID = UUID()
    var name: String = ""
    var order: Int = 0
    var defaultSets: Int = 3
    var defaultReps: Int = 8
    var template: WorkoutTemplate?

    init(
        id: UUID = UUID(),
        name: String,
        order: Int = 0,
        defaultSets: Int = 3,
        defaultReps: Int = 8,
        template: WorkoutTemplate? = nil
    ) {
        self.id = id
        self.name = name
        self.order = order
        self.defaultSets = defaultSets
        self.defaultReps = defaultReps
        self.template = template
    }
}
