import Foundation
#if canImport(SwiftData)
import SwiftData
#endif

/// Run with Tests/check.sh on macOS 14+ with Xcode 15+.
@main
struct WorkoutRegression {
    @MainActor
    static func main() throws {
        #if canImport(SwiftData)
        let schema = Schema([Workout.self, Exercise.self, ExerciseSet.self, WorkoutCategory.self,
                             WorkoutTemplate.self, TemplateExercise.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: configuration)
        let context = container.mainContext
        #else
        let context = ModelContext()
        #endif

        let category = WorkoutCategory(name: "Push", emoji: "💪", colorHex: "#FF453A")
        context.insert(category)
        let past = Date.now.startOfDay.adding(days: -2)
        let source = Workout(date: past, notes: "Original", category: category)
        let bench = Exercise(name: "Bench", order: 0)
        bench.sets = [
            ExerciseSet(reps: 8, weight: 100, order: 0, isDone: true),
            ExerciseSet(reps: 5, weight: 120, order: 1, isDone: true)
        ]
        let dips = Exercise(name: "Dips", order: 1, kind: .bodyweight)
        dips.sets = [ExerciseSet(reps: 5, weight: -10, order: 0, isDone: true)]
        let plank = Exercise(name: "Plank", order: 2, kind: .duration)
        plank.sets = [ExerciseSet(order: 0, seconds: 60, isDone: true)]
        source.exercises = [bench, dips, plank]
        context.insert(source)
        try context.save()

        let copy = WorkoutFactory.repeatSession(source, in: context)
        precondition(copy.id != source.id && copy.category?.id == category.id)
        precondition(Calendar.current.isDateInToday(copy.date) && copy.notes.isEmpty)
        precondition(!copy.isFinished && copy.totalSets == 4 && copy.completedSets == 0)
        precondition(copy.finishIssue != nil && copy.totalVolume(bodyWeight: 160, completedOnly: true) == 0)
        let exercises = copy.exercises.sorted { $0.order < $1.order }
        precondition(exercises.map(\.kind) == [.weighted, .bodyweight, .duration])
        let first = exercises[0].sortedSets[0]
        precondition(first.id != bench.sortedSets[0].id && first.weight == 100 && first.reps == 8)
        first.isDone = true
        first.weight = 110
        precondition(bench.sortedSets[0].weight == 100)
        precondition(copy.completedSets == 1 && copy.finishIssue == nil)
        precondition(copy.totalVolume(bodyWeight: 160, completedOnly: true) == 880)
        exercises[1].sets[0].isDone = true
        precondition(copy.totalVolume(bodyWeight: 160, completedOnly: true) == 1630)
        precondition(copy.totalVolume(bodyWeight: 0, completedOnly: true) == 880)
        let hold = exercises[2].sets[0]
        precondition(hold.seconds == 60)
        hold.isDone = true
        hold.seconds = 0
        precondition(copy.finishIssue?.contains("Plank") == true)
        hold.isDone = false
        first.reps = 0
        precondition(copy.finishIssue?.contains("Bench") == true)
        first.reps = 8
        precondition(copy.finishIssue == nil)
        let before = ExerciseProgress(entries: [bench, exercises[0]])
        precondition(before.sessionCount == 1 && before.points.first?.value == 120)

        copy.date = past
        try WorkoutFactory.finish(copy, in: context)
        precondition(copy.isFinished && copy.date == past && copy.totalSets == 2)
        precondition(copy.exercises.count == 2 && copy.totalVolume(bodyWeight: 160) == 1630)
        precondition(source.totalSets == 4 && source.notes == "Original")
        let sameDay = ExerciseProgress(entries: [bench, exercises[0], exercises[0]])
        precondition(sameDay.sessionCount == 2 && sameDay.points.count == 1)
        precondition(sameDay.points[0].value == 120)
        copy.date = .now
        let trend = ExerciseProgress(entries: [bench, exercises[0]])
        precondition(trend.points.map(\.value) == [120, 110])

        let blank = WorkoutFactory.blankSession(category: category, on: past, in: context)
        precondition(blank.finishIssue != nil && blank.date.startOfDay == past)
        precondition(WeightUnit.kg.parsePounds("62,5") == WeightUnit.kg.toPounds(62.5))
        precondition(WeightUnit.lb.parsePounds("135.") == 135)
        precondition(WeightUnit.lb.parsePounds("") == 0)
        precondition(WeightUnit.lb.parsePounds("nan") == nil)
        precondition(WeightUnit.kg.parsePounds("1e309") == nil)
        print("Workout regression checks passed")
    }
}
