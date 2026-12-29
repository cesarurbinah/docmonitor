import Foundation

// Incremental decoder for `Transfer-Encoding: chunked`; bytes may arrive split anywhere
nonisolated struct ChunkedDecoder {

    private nonisolated enum State {
        case size, data(Int), dataEnd, done, invalid
    }

    private static let crlf = Data("\r\n".utf8)

    private var state  = State.size
    private var buffer = Data()

    var isComplete: Bool {
        if case .done = state { return true }
        return false
    }

    mutating func decode(_ data: Data) -> Data {
        buffer.append(data)
        var output = Data()

        while true {
            switch state {
            case .size:
                guard let lineEnd = buffer.range(of: Self.crlf) else { return output }
                let line = String(decoding: buffer[buffer.startIndex..<lineEnd.lowerBound], as: UTF8.self)
                let hex  = line.split(separator: ";").first?.trimmingCharacters(in: .whitespaces) ?? ""
                buffer = Data(buffer[lineEnd.upperBound...])
                guard let size = Int(hex, radix: 16), size >= 0 else {
                    state = .invalid
                    return output
                }
                state = size == 0 ? .done : .data(size)

            case .data(let remaining):
                guard !buffer.isEmpty else { return output }
                let count = min(remaining, buffer.count)
                output.append(Data(buffer.prefix(count)))
                buffer = Data(buffer.dropFirst(count))
                state  = count == remaining ? .dataEnd : .data(remaining - count)

            case .dataEnd:
                guard buffer.count >= 2 else { return output }
                buffer = Data(buffer.dropFirst(2))
                state  = .size

            case .done, .invalid:
                return output
            }
        }
    }
}
