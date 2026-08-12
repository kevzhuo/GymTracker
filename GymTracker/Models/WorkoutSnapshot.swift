import Foundation
import SwiftData

/// A plain-value copy of a workout's structure, captured before deletion so it
/// can be rebuilt if the user taps Undo. Holds primitives plus a reference to
/// the (still-living) category.
struct WorkoutSnapshot {
    struct SetSnapshot {
        let reps: Int
        let weight: Double
        let order: Int
        let seconds: Int
        let isDone: Bool
    }

    struct ExerciseSnapshot {
        let name: String
        let order: Int
        let kind: ExerciseKind
        let sets: [SetSnapshot]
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
                    kind: ex.kind,
                    sets: ex.sortedSets.map {
                        SetSnapshot(reps: $0.reps, weight: $0.weight, order: $0.order,
                                    seconds: $0.seconds, isDone: $0.isDone)
                    }
                )
            }
    }

    /// Reconstruct the workout as a new object graph in the given context.
    ///
    /// Defaults to restoring a *finished* workout: undoing a History deletion has
    /// to put the workout back in History, not resurrect it as an in-progress
    /// session in the Home banner. Pass `isFinished: false` to undo discarding a
    /// live session, which should return to the banner. Per-set completion is
    /// preserved either way.
    func restore(into context: ModelContext, isFinished: Bool = true) {
        let workout = Workout(date: date, notes: notes, isFinished: isFinished, category: category)
        context.insert(workout)
        for ex in exercises {
            let newEx = Exercise(name: ex.name, order: ex.order, kind: ex.kind, workout: workout)
            context.insert(newEx)
            workout.exercises.append(newEx)
            for s in ex.sets {
                let newSet = ExerciseSet(reps: s.reps, weight: s.weight, order: s.order,
                                         seconds: s.seconds, isDone: s.isDone, exercise: newEx)
                context.insert(newSet)
                newEx.sets.append(newSet)
            }
        }
        try? context.save()
    }
}
