import Foundation
import SwiftData

/// A plain-value copy of a workout's structure, captured before deletion so it
/// can be rebuilt if the user taps Undo. Holds primitives plus a reference to
/// the (still-living) category.
struct WorkoutSnapshot {
    struct ExerciseSnapshot {
        let name: String
        let order: Int
        let sets: [(reps: Int, weight: Double, order: Int)]
    }

    let date: Date
    let notes: String
    let category: WorkoutCategory?
    let exercises: [ExerciseSnapshot]

    init(_ workout: Workout) {
        date = workout.date
        notes = workout.notes
        category = workout.category
        exercises = workout.exercises
            .sorted { $0.order < $1.order }
            .map { ex in
                ExerciseSnapshot(
                    name: ex.name,
                    order: ex.order,
                    sets: ex.sortedSets.map { ($0.reps, $0.weight, $0.order) }
                )
            }
    }

    /// Reconstruct the workout as a new object graph in the given context.
    func restore(into context: ModelContext) {
        let workout = Workout(date: date, notes: notes, category: category)
        context.insert(workout)
        for ex in exercises {
            let newEx = Exercise(name: ex.name, order: ex.order, workout: workout)
            context.insert(newEx)
            workout.exercises.append(newEx)
            for s in ex.sets {
                let newSet = ExerciseSet(reps: s.reps, weight: s.weight, order: s.order, exercise: newEx)
                context.insert(newSet)
                newEx.sets.append(newSet)
            }
        }
        try? context.save()
    }
}
