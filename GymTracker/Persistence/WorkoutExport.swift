import Foundation
import SwiftData

/// Serializes the whole workout history to a file the user can keep.
///
/// The app's data lives only in its sandbox — uninstalling deletes it, and there
/// is no server copy. This is the escape hatch: JSON round-trips every field
/// (including exercise kind and set completion), CSV is for spreadsheets.
enum WorkoutExport {

    // MARK: - Codable shapes

    struct Archive: Codable {
        let exportedAt: Date
        let appVersion: String
        /// Weights are always pounds here, regardless of display preference, so
        /// the file means the same thing whatever the app is set to.
        let weightUnit = "lb"
        let categories: [CategoryDTO]
        let templates: [TemplateDTO]
        let workouts: [WorkoutDTO]
    }

    struct CategoryDTO: Codable {
        let id: UUID
        let name: String
        let emoji: String
        let colorHex: String
        let createdAt: Date
    }

    struct TemplateDTO: Codable {
        let id: UUID
        let name: String
        let createdAt: Date
        let category: String?
        let exercises: [TemplateExerciseDTO]
    }

    struct TemplateExerciseDTO: Codable {
        let name: String
        let order: Int
        let defaultSets: Int
        let defaultReps: Int
        let defaultSeconds: Int
        let kind: ExerciseKind
    }

    struct WorkoutDTO: Codable {
        let id: UUID
        let date: Date
        let notes: String
        let isFinished: Bool
        let category: String?
        let exercises: [ExerciseDTO]
    }

    struct ExerciseDTO: Codable {
        let name: String
        let order: Int
        let kind: ExerciseKind
        let sets: [SetDTO]
    }

    struct SetDTO: Codable {
        let order: Int
        let reps: Int
        /// Pounds. For bodyweight exercises this is *added* load.
        let weight: Double
        let seconds: Int
        let isDone: Bool
    }

    // MARK: - Building

    static func archive(from context: ModelContext) throws -> Archive {
        let categories = try context.fetch(
            FetchDescriptor<WorkoutCategory>(sortBy: [SortDescriptor(\.createdAt)])
        )
        let templates = try context.fetch(
            FetchDescriptor<WorkoutTemplate>(sortBy: [SortDescriptor(\.createdAt)])
        )
        let workouts = try context.fetch(
            FetchDescriptor<Workout>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        )

        return Archive(
            exportedAt: .now,
            appVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0",
            categories: categories.map {
                CategoryDTO(id: $0.id, name: $0.name, emoji: $0.emoji,
                            colorHex: $0.colorHex, createdAt: $0.createdAt)
            },
            templates: templates.map { template in
                TemplateDTO(
                    id: template.id,
                    name: template.name,
                    createdAt: template.createdAt,
                    category: template.category?.name,
                    exercises: template.sortedExercises.map {
                        TemplateExerciseDTO(name: $0.name, order: $0.order,
                                            defaultSets: $0.defaultSets, defaultReps: $0.defaultReps,
                                            defaultSeconds: $0.defaultSeconds, kind: $0.kind)
                    }
                )
            },
            workouts: workouts.map { workout in
                WorkoutDTO(
                    id: workout.id,
                    date: workout.date,
                    notes: workout.notes,
                    isFinished: workout.isFinished,
                    category: workout.category?.name,
                    exercises: workout.exercises
                        .sorted { $0.order < $1.order }
                        .map { ex in
                            ExerciseDTO(
                                name: ex.name, order: ex.order, kind: ex.kind,
                                sets: ex.sortedSets.map {
                                    SetDTO(order: $0.order, reps: $0.reps, weight: $0.weight,
                                           seconds: $0.seconds, isDone: $0.isDone)
                                }
                            )
                        }
                )
            }
        )
    }

    // MARK: - Writing

    /// Write JSON to a temp file and return its URL, ready for a `ShareLink`.
    static func writeJSON(from context: ModelContext) throws -> URL {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(archive(from: context))
        return try write(data, extension: "json")
    }

    /// One row per set — the shape a spreadsheet expects.
    static func writeCSV(from context: ModelContext) throws -> URL {
        let archive = try archive(from: context)
        let formatter = ISO8601DateFormatter()

        var rows = ["date,category,exercise,kind,set,reps,weight_lb,seconds,completed,notes"]
        for workout in archive.workouts {
            for exercise in workout.exercises {
                for (index, set) in exercise.sets.enumerated() {
                    rows.append([
                        formatter.string(from: workout.date),
                        escape(workout.category ?? ""),
                        escape(exercise.name),
                        exercise.kind.rawValue,
                        "\(index + 1)",
                        "\(set.reps)",
                        "\(set.weight)",
                        "\(set.seconds)",
                        set.isDone ? "yes" : "no",
                        escape(workout.notes)
                    ].joined(separator: ","))
                }
            }
        }
        let data = Data(rows.joined(separator: "\n").utf8)
        return try write(data, extension: "csv")
    }

    /// Quote a CSV field when it contains a delimiter, quote or newline —
    /// exercise names and notes are free text and routinely contain commas.
    private static func escape(_ value: String) -> String {
        guard value.contains(where: { ",\"\n\r".contains($0) }) else { return value }
        return "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
    }

    private static func write(_ data: Data, extension ext: String) throws -> URL {
        let stamp = ISO8601DateFormatter.fileStamp.string(from: .now)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("GymTracker-\(stamp).\(ext)")
        try data.write(to: url, options: .atomic)
        return url
    }
}

private extension ISO8601DateFormatter {
    /// Filename-safe: no colons, no separators.
    static let fileStamp: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withYear, .withMonth, .withDay]
        f.timeZone = .current
        return f
    }()
}
