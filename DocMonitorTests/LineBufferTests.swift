import Foundation
import Testing
@testable import DocMonitor

struct LineBufferTests {

    @Test func emitsOnlyCompleteLines() {
        var buffer  = LineBuffer()
        let partial = buffer.append(Data("Step 1".utf8))
        let lines   = buffer.append(Data("/2\nStep".utf8))
        let rest    = buffer.flush()

        #expect(partial == nil)
        #expect(lines == "Step 1/2\n")
        #expect(rest == "Step")
    }

    @Test func keepsSplitCharactersWhole() {
        var buffer = LineBuffer()
        var output = ""
        for byte in Array("é ✓\n".utf8) {
            output += buffer.append(Data([byte])) ?? ""
        }
        #expect(output == "é ✓\n")
    }
}
