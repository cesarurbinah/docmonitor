import Foundation

// Splits a byte stream on newlines, so a UTF-8 character is never cut in half
nonisolated struct LineBuffer {
    private var pending = Data()

    // The complete lines received so far, or nil if there is none yet
    mutating func append(_ data: Data) -> String? {
        pending.append(data)
        guard let last = pending.lastIndex(of: 0x0A) else { return nil }
        let text = String(decoding: pending[...last], as: UTF8.self)
        pending  = Data(pending[pending.index(after: last)...])
        return text
    }

    // Whatever is left after the last newline
    mutating func flush() -> String {
        let text = String(decoding: pending, as: UTF8.self)
        pending  = Data()
        return text
    }
}
