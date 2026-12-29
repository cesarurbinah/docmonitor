import Foundation

// Turns the raw bytes of `POST /images/create` into progress messages and a final result
nonisolated struct PullStreamDecoder {

    // One line of the stream: progress, a mid-stream error, or an HTTP-level message
    private nonisolated struct Event: Decodable {
        let status: String?
        let progress: String?
        let error: String?
        let message: String?
    }

    private static let headerEnd = Data("\r\n\r\n".utf8)

    private var head    = Data()
    private var pending = Data()    // body bytes not yet closed by a newline
    private var statusCode: Int?
    private var chunked: ChunkedDecoder?
    private var failure: String?

    var isComplete: Bool { chunked?.isComplete ?? false }

    mutating func consume(_ data: Data) -> [String] {
        var body = data

        if statusCode == nil {
            head.append(data)
            guard let end = head.range(of: Self.headerEnd) else { return [] }
            let text = String(decoding: head[head.startIndex..<end.lowerBound], as: UTF8.self)
            statusCode = DockerClient.statusCode(inHead: text)
            if text.lowercased().contains("transfer-encoding: chunked") { chunked = ChunkedDecoder() }
            body = Data(head[end.upperBound...])
        }

        if var decoder = chunked {
            body    = decoder.decode(body)
            chunked = decoder
        }
        pending.append(body)

        var messages: [String] = []
        while let newline = pending.firstIndex(of: 0x0A) {
            let line = Data(pending[pending.startIndex..<newline])
            pending  = Data(pending[pending.index(after: newline)...])
            if let message = handle(line) { messages.append(message) }
        }
        return messages
    }

    // Call once the stream ends; throws unless the pull really succeeded
    mutating func finish() throws {
        _ = handle(pending)    // error bodies may lack a trailing newline
        pending = Data()

        guard let statusCode else { throw DockerError.emptyResponse }
        guard statusCode == 200 else {
            throw DockerError.requestFailed(failure ?? "Docker returned status \(statusCode)")
        }
        if let failure { throw DockerError.requestFailed(failure) }
        if let chunked, !chunked.isComplete {
            throw DockerError.requestFailed("Connection to Docker was interrupted")
        }
    }

    private mutating func handle(_ line: Data) -> String? {
        guard let event = try? JSONDecoder().decode(Event.self, from: line) else { return nil }
        if let error = event.error ?? event.message {
            failure = error
            return nil
        }
        guard let status = event.status else { return nil }
        let progress = event.progress ?? ""
        return progress.isEmpty ? status : "\(status) \(progress)"
    }
}
