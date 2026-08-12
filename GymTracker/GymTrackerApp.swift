import SwiftUI
import SwiftData

@main
struct GymTrackerApp: App {
    let container: ModelContainer

    /// Cross-device iCloud sync (CloudKit data + key-value settings).
    ///
    /// Requires a **paid Apple Developer Program** account — free "Personal Team"
    /// accounts can't use the iCloud or Push Notifications capabilities, so this is
    /// `false`. To enable sync later: flip to `true`, then in Xcode → target →
    /// Signing & Capabilities re-add **iCloud (CloudKit, Key-value storage)** and
    /// **Background Modes → Remote notifications** (which restores
    /// `CODE_SIGN_ENTITLEMENTS`, the container id, and the background mode).
    static let iCloudSyncEnabled = false

    /// `UserDefaults` key holding the path of the most recently quarantined
    /// store, so Settings can offer it up for export. Absent when nothing failed.
    static let recoveredStoreKey = "lastRecoveredStorePath"

    init() {
        container = Self.makeContainer()
        // Start iCloud key-value settings sync before seeding so the synced
        // "didSeedStarters" flag is pulled in first and a second device skips re-seeding.
        if Self.iCloudSyncEnabled {
            SettingsSync.start()
        }
        SampleData.seedIfNeeded(context: container.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
        }
        .modelContainer(container)
    }
}

private extension GymTrackerApp {
    /// Every SwiftData model type backing the app.
    static let schema = Schema([
        WorkoutCategory.self, Workout.self, Exercise.self,
        ExerciseSet.self, WorkoutTemplate.self, TemplateExercise.self
    ])

    /// Build the persistent store, recovering gracefully instead of crashing.
    ///
    /// On a real device the on-disk store can fail to open — most often when a
    /// schema change leaves behind an incompatible store from a previous build.
    /// We try, in order: the normal on-disk store → wiping that store and
    /// recreating it → an in-memory store as a last resort, so the app always
    /// launches to a working UI rather than a blank screen.
    static func makeContainer() -> ModelContainer {
        // When sync is enabled, back the store with a CloudKit private database so
        // data syncs across the user's devices (same Apple ID). Otherwise use a
        // plain local store — required on free accounts, which can't use iCloud.
        // The models are already CloudKit-compatible either way, so toggling
        // `iCloudSyncEnabled` needs no schema changes.
        let config = iCloudSyncEnabled
            ? ModelConfiguration(schema: schema, isStoredInMemoryOnly: false,
                                 cloudKitDatabase: .private("iCloud.com.kevinzhuo.GymTracker"))
            : ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: config)
        } catch {
            // Move the unreadable store aside rather than deleting it, then let
            // SwiftData create a fresh one in its place. The realistic failure is
            // an incompatible schema we can't read — but a transient I/O error
            // looks identical from here, and deleting on that would silently
            // destroy every workout the user has ever logged. Quarantining keeps
            // the file recoverable (Settings → Recovered data).
            print("⚠️ ModelContainer init failed: \(error). Quarantining the store and starting fresh.")
            quarantineStore(at: config.url)
        }

        do {
            return try ModelContainer(for: schema, configurations: config)
        } catch {
            print("⚠️ Persistent store still unavailable: \(error). Falling back to in-memory.")
        }

        do {
            let memory = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            return try ModelContainer(for: schema, configurations: memory)
        } catch {
            // An in-memory store has no external dependencies; if even this
            // fails the runtime is fundamentally broken and there's nothing to
            // recover to.
            fatalError("Unable to create an in-memory ModelContainer: \(error)")
        }
    }

    /// Move the unreadable SwiftData store and its write-ahead-log siblings
    /// aside so a fresh one can be created in their place.
    ///
    /// The file is renamed, never deleted: if the failure was transient, the
    /// user's data is still sitting there and can be recovered by hand. We
    /// record the destination so `SettingsView` can surface a share sheet.
    static func quarantineStore(at url: URL) {
        let fileManager = FileManager.default
        let stamp = ISO8601DateFormatter.quarantineStamp.string(from: .now)
        let quarantined = url
            .deletingLastPathComponent()
            .appendingPathComponent("store-corrupt-\(stamp).sqlite")

        var movedAny = false
        for suffix in ["", "-wal", "-shm"] {
            let source = URL(fileURLWithPath: url.path + suffix)
            guard fileManager.fileExists(atPath: source.path) else { continue }
            let destination = URL(fileURLWithPath: quarantined.path + suffix)
            do {
                try fileManager.moveItem(at: source, to: destination)
                movedAny = true
            } catch {
                // If it can't be moved it also can't be left in place, or the
                // retry below fails the same way. Removing is the last resort.
                print("⚠️ Could not quarantine \(source.lastPathComponent): \(error). Removing it.")
                try? fileManager.removeItem(at: source)
            }
        }

        if movedAny {
            UserDefaults.standard.set(quarantined.path, forKey: recoveredStoreKey)
            print("ℹ️ Previous store preserved at \(quarantined.path)")
        }
    }
}

private extension ISO8601DateFormatter {
    /// Colons are legal in HFS+/APFS filenames but confusing in paths, so use a
    /// compact, sortable stamp instead of the default representation.
    static let quarantineStamp: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withYear, .withMonth, .withDay, .withTime]
        f.timeZone = .current
        return f
    }()
}
