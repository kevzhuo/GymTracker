import Foundation
import SwiftData

/// Creates live workout sessions. Shared by the Log tab and the Home heatmap's
/// "log a workout here" action so both produce identical object graphs.
///
/// Every workout starts `isFinished: false` — it only counts toward History, the
/// streak and the heatmap once the user taps Finish. That's what lets an
/// abandoned session be resumed from Home instead of silently polluting the data.
enum WorkoutFactory {

    /// Normalize a user-chosen log date.
    ///
    /// Today keeps the current clock time, so a session logged now sorts and
    /// reads naturally. A backdated day is stamped at noon: the user picked a
    /// day, not a moment, and noon avoids midnight-boundary surprises across
    /// time zones while still formatting sensibly in History's time column.
    static func sessionDate(for chosen: Date) -> Date {
        let calendar = Calendar.current
        if calendar.isDateInToday(chosen) { return .now }
        return calendar.date(bySettingHour: 12, minute: 0, second: 0, of: chosen) ?? chosen
    }

    /// A blank session for the given category.
    @discardableResult
    static func blankSession(
        category: WorkoutCategory,
        on date: Date,
        in context: ModelContext
    ) -> Workout {
        let workout = Workout(date: sessionDate(for: date), isFinished: false, category: category)
        context.insert(workout)
        try? context.save()
        return workout
    }

    /// Both Repeat actions start an independent checklist for today. Link each
    /// child through the parent only, letting SwiftData maintain the inverse.
    static func repeatSession(_ source: Workout, in context: ModelContext) -> Workout {
        let session = Workout(isFinished: false, category: source.category)
        session.exercises = source.exercises.sorted { $0.order < $1.order }.map { original in
            let copy = Exercise(name: original.name, order: original.order, kind: original.kind)
            copy.sets = original.sortedSets.map { set in
                ExerciseSet(reps: set.reps, weight: set.weight, order: set.order,
                            seconds: set.seconds, isDone: false)
            }
            return copy
        }
        context.insert(session)
        try? context.save()
        return session
    }

    /// Checkpoint the draft before pruning so a failed final write can be
    /// rolled back without losing the sets that were just entered.
    static func finish(_ workout: Workout, in context: ModelContext) throws {
        try context.save()
        for exercise in workout.exercises {
            if !exercise.sets.contains(where: \.isDone) {
                context.delete(exercise)
            } else {
                for set in exercise.sets where !set.isDone {
                    context.delete(set)
                }
            }
        }
        if Calendar.current.isDateInToday(workout.date) {
            workout.date = .now
        }
        workout.isFinished = true
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    /// A session pre-filled from a template's exercises and target sets.
    ///
    /// Sets are created unperformed (`isDone: false`) so the session reads as a
    /// checklist; `finishWorkout()` prunes any the user never completes.
    @discardableResult
    static func session(
        from template: WorkoutTemplate,
        on date: Date,
        in context: ModelContext
    ) -> Workout {
        let workout = Workout(date: sessionDate(for: date), isFinished: false,
                              category: template.category)
        context.insert(workout)

        for templateExercise in template.sortedExercises {
            let exercise = Exercise(
                name: templateExercise.name,
                order: templateExercise.order,
                kind: templateExercise.kind,
                workout: workout
            )
            context.insert(exercise)
            workout.exercises.append(exercise)

            for setIndex in 0..<max(1, templateExercise.defaultSets) {
                let set = ExerciseSet(
                    reps: templateExercise.kind == .duration ? 0 : templateExercise.defaultReps,
                    weight: 0,
                    order: setIndex,
                    seconds: templateExercise.kind == .duration ? templateExercise.defaultSeconds : 0,
                    isDone: false,
                    exercise: exercise
                )
                context.insert(set)
                exercise.sets.append(set)
            }
        }

        try? context.save()
        return workout
    }
}
