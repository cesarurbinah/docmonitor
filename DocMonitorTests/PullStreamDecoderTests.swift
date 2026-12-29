import Foundation
import Testing
@testable import DocMonitor

struct PullStreamDecoderTests {

    private func response(_ chunks: [String], status: String = "200 OK", terminated: Bool = true) -> Data {
        var text = "HTTP/1.1 \(status)\r\nTransfer-Encoding: chunked\r\n\r\n"
        for chunk in chunks {
            text += "\(String(chunk.utf8.count, radix: 16))\r\n\(chunk)\r\n"
        }
        if terminated { text += "0\r\n\r\n" }
        return Data(text.utf8)
    }

    private func run(_ data: Data, step: Int = .max) -> (messages: [String], failure: String?) {
        var decoder  = PullStreamDecoder()
        var messages: [String] = []
        var rest = data
        while !rest.isEmpty {
            messages += decoder.consume(Data(rest.prefix(step)))
            rest = Data(rest.dropFirst(step))
        }
        do {
            try decoder.finish()
            return (messages, nil)
        } catch {
            return (messages, (error as? DockerError)?.errorDescription)
        }
    }

    @Test func survivesBytesSplitAnywhere() {
        let data = response([
            "{\"status\":\"Descargando capa é\"}\r\n",
            "{\"status\":\"Downloading\",\"progress\":\"[=> ]\"}\r\n",
        ])
        for step in [1, 3, 7, data.count] {
            let result = run(data, step: step)
            #expect(result.messages == ["Descargando capa é", "Downloading [=> ]"], "step \(step)")
            #expect(result.failure == nil, "step \(step)")
        }
    }

    @Test func keepsAnErrorSplitAcrossChunks() {
        #expect(run(response(["{\"error\":\"den", "ied\"}\r\n"])).failure == "denied")
    }

    @Test func reportsTheDaemonMessageForHTTPErrors() {
        let data = response(["{\"message\":\"not found\"}"], status: "404 Not Found")
        #expect(run(data).failure == "not found")
    }

    @Test func treatsATruncatedStreamAsFailure() {
        let data = response(["{\"status\":\"Downloading\"}\r\n"], terminated: false)
        #expect(run(data).failure == "Connection to Docker was interrupted")
    }
}
