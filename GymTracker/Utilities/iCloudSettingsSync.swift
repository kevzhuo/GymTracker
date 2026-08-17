import Foundation

/// Mirrors a small set of preference keys between `UserDefaults.standard` and
/// `NSUbiquitousKeyValueStore` so settings follow the user across devices on the
/// same Apple ID — without changing any view's existing `@AppStorage` usage.
///
/// `@AppStorage` observes `UserDefaults`, so a cloud-pulled write refreshes the UI
/// automatically, and `Haptics.isEnabled` (which reads `UserDefaults`) keeps working.
enum SettingsSync {
    /// Keys to keep in sync. `didSeedStarters` is included so the one-time starter
    /// seed doesn't run again on a second device (see `SampleData.seedIfNeeded`).
    static let keys = ["weightUnit", "bodyWeightLb", "hapticsEnabled", "heatmapRange", "didSeedStarters"]

    private static let coordinator = Coordinator()

    /// Call once at launch, before seeding, so cloud values land in `UserDefaults`
    /// before any view renders.
    static func start() {
        let kvs = NSUbiquitousKeyValueStore.default
        // Pull existing cloud values down so this device adopts them immediately.
        for key in keys {
            if let value = kvs.object(forKey: key) {
                UserDefaults.standard.set(value, forKey: key)
            }
        }
        coordinator.register()
        kvs.synchronize()
    }
}

private final class Coordinator {
    private var registered = false

    func register() {
        guard !registered else { return }
        registered = true
        NotificationCenter.default.addObserver(
            self, selector: #selector(cloudChanged(_:)),
            name: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: NSUbiquitousKeyValueStore.default)
        NotificationCenter.default.addObserver(
            self, selector: #selector(localChanged),
            name: UserDefaults.didChangeNotification, object: nil)
    }

    /// iCloud → device. Fires only for *external* changes, so it can't loop with
    /// our own local writes.
    @objc private func cloudChanged(_ note: Notification) {
        let kvs = NSUbiquitousKeyValueStore.default
        let changed = (note.userInfo?[NSUbiquitousKeyValueStoreChangedKeysKey] as? [String])
            ?? SettingsSync.keys
        for key in changed where SettingsSync.keys.contains(key) {
            let cloud = kvs.object(forKey: key)
            if !equal(cloud, UserDefaults.standard.object(forKey: key)) {
                UserDefaults.standard.set(cloud, forKey: key)
            }
        }
    }

    /// device → iCloud. Writes only when the value actually differs, which breaks
    /// the cloudChanged → set(UserDefaults) → localChanged → set(KVS) cycle.
    @objc private func localChanged() {
        let kvs = NSUbiquitousKeyValueStore.default
        var didWrite = false
        for key in SettingsSync.keys {
            guard let local = UserDefaults.standard.object(forKey: key) else { continue }
            if !equal(local, kvs.object(forKey: key)) {
                kvs.set(local, forKey: key)
                didWrite = true
            }
        }
        if didWrite { kvs.synchronize() }
    }

    private func equal(_ a: Any?, _ b: Any?) -> Bool {
        switch (a, b) {
        case (nil, nil): return true
        case let (x?, y?): return (x as? NSObject) == (y as? NSObject)
        default: return false
        }
    }
}
