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

    /// `ExerciseKind.rawValue`, carried onto the `Exercise` this row creates so a
    /// pull-ups template produces bodyweight exercises. See `Exercise.kindRaw`.
    var kindRaw: String = ExerciseKind.weighted.rawValue

    /// Default hold, in seconds, for `.duration` rows.
    var defaultSeconds: Int = 30

    var template: WorkoutTemplate?

    var kind: ExerciseKind {
        get { ExerciseKind(rawValue: kindRaw) ?? .weighted }
        set { kindRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        name: String,
        order: Int = 0,
        defaultSets: Int = 3,
        defaultReps: Int = 8,
        kind: ExerciseKind = .weighted,
        defaultSeconds: Int = 30,
        template: WorkoutTemplate? = nil
    ) {
        self.id = id
        self.name = name
        self.order = order
        self.defaultSets = defaultSets
        self.defaultReps = defaultReps
        self.kindRaw = kind.rawValue
        self.defaultSeconds = defaultSeconds
        self.template = template
    }
}
