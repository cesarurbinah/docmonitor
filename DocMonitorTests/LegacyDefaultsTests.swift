import Foundation
import Testing
@testable import DocMonitor

struct LegacyDefaultsTests {

    // Throwaway domains, so the real settings are never touched
    private let legacy  = "DocMonitorTests.legacy.\(UUID().uuidString)"
    private let current = "DocMonitorTests.current.\(UUID().uuidString)"

    private func migratedInterval(existing: Int?) -> Int? {
        let defaults = UserDefaults.standard
        defer {
            defaults.removePersistentDomain(forName: legacy)
            defaults.removePersistentDomain(forName: current)
        }
        defaults.setPersistentDomain(["refreshInterval": 10], forName: legacy)
        if let existing {
            defaults.setPersistentDomain(["refreshInterval": existing], forName: current)
        }
        LegacyDefaults.migrate(from: legacy, to: current)
        return defaults.persistentDomain(forName: current)?["refreshInterval"] as? Int
    }

    @Test func copiesTheOldSettings() {
        #expect(migratedInterval(existing: nil) == 10)
    }

    @Test func keepsNewerSettings() {
        #expect(migratedInterval(existing: 3) == 3)
    }
}
