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
            // Recreate the store from scratch. This discards whatever is on
            // disk — acceptable here because the store is local-only and the
            // realistic failure is an incompatible schema we can't read anyway,
            // but it does mean a transient open failure would drop saved data.
            print("⚠️ ModelContainer init failed: \(error). Recreating the store from scratch.")
            destroyStore(at: config.url)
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

    /// Delete the SwiftData store and its write-ahead-log siblings so a fresh
    /// one can be created in its place.
    static func destroyStore(at url: URL) {
        let fileManager = FileManager.default
        for suffix in ["", "-wal", "-shm"] {
            let sidecar = URL(fileURLWithPath: url.path + suffix)
            try? fileManager.removeItem(at: sidecar)
        }
    }
}
