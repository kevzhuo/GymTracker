import Foundation

/// The weight unit used for *display and input*. Storage stays canonical in
/// pounds (`ExerciseSet.weight`) — we only convert at the UI boundary so a
/// user switching units never mutates their logged data.
///
/// Persist the user's choice with `@AppStorage("weightUnit")`, which supports
/// this enum directly because its raw value is a `String`.
enum WeightUnit: String, CaseIterable, Identifiable {
    case lb
    case kg

    var id: String { rawValue }

    /// Short symbol shown next to a number, e.g. "135 lb".
    var symbol: String { self == .lb ? "lb" : "kg" }

    /// Full label for settings rows.
    var label: String { self == .lb ? "Pounds (lb)" : "Kilograms (kg)" }

    private static let poundsPerKilogram = 2.2046226218

    /// Canonical pounds → this unit's display value.
    func fromPounds(_ pounds: Double) -> Double {
        self == .lb ? pounds : pounds / Self.poundsPerKilogram
    }

    /// A display value typed in this unit → canonical pounds for storage.
    func toPounds(_ value: Double) -> Double {
        self == .lb ? value : value * Self.poundsPerKilogram
    }

    /// Accept both decimal keypad separators. A cleared field resets the load.
    func parsePounds(_ text: String) -> Double? {
        if text.isEmpty || text == "." || text == "," { return 0 }
        guard let value = Double(text.replacingOccurrences(of: ",", with: ".")) else { return nil }
        let pounds = toPounds(value)
        return pounds.isFinite ? pounds : nil
    }

    /// Format a canonical-pounds weight as a bare number in this unit
    /// (no trailing ".0", one decimal otherwise). No unit suffix.
    func format(_ pounds: Double) -> String {
        let v = fromPounds(pounds)
        if let whole = Int(exactly: v) { return String(whole) }
        return String(format: "%.1f", v)
    }

    /// Format with the unit symbol appended, e.g. "135 lb".
    func formatted(_ pounds: Double) -> String { "\(format(pounds)) \(symbol)" }
}
