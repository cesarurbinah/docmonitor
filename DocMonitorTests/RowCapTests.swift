import Foundation
import Testing
@testable import DocMonitor

struct RowCapTests {

    @Test func showsEverythingUpToTheCap() {
        #expect(RowCap.height(contentHeight: 200, rowCount: 5) == nil)
        #expect(RowCap.height(contentHeight: 0, rowCount: 9) == nil)
    }

    @Test func showsFiveAndAHalfRowsBeyondIt() {
        #expect(RowCap.height(contentHeight: 400, rowCount: 10) == 220)
    }
}
