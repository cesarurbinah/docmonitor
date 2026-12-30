import Foundation

// Settings saved before the bundle identifier changed live in another defaults domain
nonisolated enum LegacyDefaults {
    static let domain = "com.cessadev.DocMonitor"

    // Copies only while the new domain is still empty, so it never overwrites newer settings
    static func migrate(
        from legacy: String = LegacyDefaults.domain,
        to current: String? = Bundle.main.bundleIdentifier,
        in defaults: UserDefaults = .standard
    ) {
        guard let current,
              defaults.persistentDomain(forName: current) == nil,
              let settings = defaults.persistentDomain(forName: legacy) else { return }
        defaults.setPersistentDomain(settings, forName: current)
    }
}
