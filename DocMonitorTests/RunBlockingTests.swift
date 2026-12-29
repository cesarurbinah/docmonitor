import Foundation
import Testing
@testable import DocMonitor

@MainActor
struct RunBlockingTests {

    @Test func runsOffTheMainThread() async throws {
        let onMainThread = try await runBlocking { Thread.isMainThread }
        #expect(!onMainThread)
    }
}
