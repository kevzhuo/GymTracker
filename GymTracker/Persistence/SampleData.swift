import Foundation
import SwiftData

enum SampleData {
    private static let seededKey = "didSeedStarters"

    /// Seed three starter categories on first launch — but only once per iCloud
    /// account. The `didSeedStarters` flag is synced via `SettingsSync`, so a second
    /// device that already received the account's categories won't seed duplicates
    /// (CloudKit can't dedupe them once `.unique` is removed). `SettingsSync.start()`
    /// must run before this so the flag is pulled from iCloud first.
    static func seedIfNeeded(context: ModelContext) {
        if UserDefaults.standard.bool(forKey: seededKey) { return }

        let descriptor = FetchDescriptor<WorkoutCategory>()
        let existing = (try? context.fetch(descriptor)) ?? []
        guard existing.isEmpty else {
            // Data already present (e.g. synced in) — mark seeded so we never add starters.
            UserDefaults.standard.set(true, forKey: seededKey)
            return
        }

        let starters: [(String, String, String)] = [
            ("Push", "💪", "#FF453A"),
            ("Pull", "🏋️", "#0A84FF"),
            ("Legs", "🦵", "#30D158")
        ]
        for (name, emoji, hex) in starters {
            context.insert(WorkoutCategory(name: name, emoji: emoji, colorHex: hex))
        }
        try? context.save()
        // Mirrored to iCloud by SettingsSync's UserDefaults observer.
        UserDefaults.standard.set(true, forKey: seededKey)
    }
}
