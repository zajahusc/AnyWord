import Foundation

@MainActor
class ScoreManager: ObservableObject {
    static let shared = ScoreManager()

    @Published var lifetimeScore: Int

    private let localKey = "lifetimeScore"
    private let cloudStore = NSUbiquitousKeyValueStore.default

    private init() {
        let local = UserDefaults.standard.integer(forKey: localKey)
        let cloud = Int(cloudStore.longLong(forKey: localKey))
        let best = max(local, cloud)
        self.lifetimeScore = best

        // Sync the winning value everywhere on launch
        UserDefaults.standard.set(best, forKey: localKey)
        cloudStore.set(Int64(best), forKey: localKey)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(cloudDidChange(_:)),
            name: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: cloudStore
        )
        cloudStore.synchronize()
    }

    func addPoints(_ points: Int) {
        lifetimeScore += points
        persist()
    }

    /// Deducts points (e.g. for buying a letter hint). Returns false if the balance is insufficient.
    @discardableResult
    func spendPoints(_ points: Int) -> Bool {
        guard points > 0, lifetimeScore >= points else { return false }
        lifetimeScore -= points
        persist()
        return true
    }

    private func persist() {
        UserDefaults.standard.set(lifetimeScore, forKey: localKey)
        cloudStore.set(Int64(lifetimeScore), forKey: localKey)
    }

    @objc private func cloudDidChange(_ notification: Notification) {
        let cloud = Int(cloudStore.longLong(forKey: localKey))
        if cloud > lifetimeScore {
            Task { @MainActor in
                lifetimeScore = cloud
                UserDefaults.standard.set(cloud, forKey: localKey)
            }
        }
    }
}
