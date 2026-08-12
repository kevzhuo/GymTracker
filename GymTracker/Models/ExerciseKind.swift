import Foundation

/// How an exercise is measured. Determines what `ExerciseSet` fields mean, how
/// volume is computed, and what counts as a personal record.
///
/// Stored as a `String` raw value (`kindRaw`) rather than the enum itself —
/// SwiftData/CloudKit only persists primitives, and a raw string keeps the store
/// readable and migration-safe.
enum ExerciseKind: String, CaseIterable, Identifiable, Codable {
    /// Reps against an external load: barbell, dumbbell, machine.
    /// `reps` × `weight`.
    case weighted

    /// Reps against your own bodyweight: pull-ups, push-ups, dips.
    /// `reps` is the count; `weight` is *added* load on top of bodyweight —
    /// 0 for plain sets, positive for a weight belt, negative for assisted.
    case bodyweight

    /// Held or timed work: planks, hangs, cardio intervals.
    /// `seconds` carries the value; `reps` and `weight` are unused.
    case duration

    var id: String { rawValue }

    var label: String {
        switch self {
        case .weighted: return "Weighted"
        case .bodyweight: return "Bodyweight"
        case .duration: return "Time"
        }
    }

    var symbolName: String {
        switch self {
        case .weighted: return "scalemass"
        case .bodyweight: return "figure.strengthtraining.functional"
        case .duration: return "stopwatch"
        }
    }

    /// What "better" means for this kind, used for PR detection and the
    /// Progress chart: heaviest weight, most reps, or longest hold.
    var metricLabel: String {
        switch self {
        case .weighted: return "Max weight"
        case .bodyweight: return "Max reps"
        case .duration: return "Longest hold"
        }
    }
}

/// Format a duration in seconds as `m:ss`, or `h:mm:ss` past an hour.
func formatSeconds(_ total: Int) -> String {
    let h = total / 3600
    let m = (total % 3600) / 60
    let s = total % 60
    if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
    return String(format: "%d:%02d", m, s)
}
