import Foundation

// An image reference split the way `POST /images/create` expects it
nonisolated struct ImageReference {
    let image: String
    let tag: String?    // nil for digest references

    init?(_ input: String) {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !text.contains(where: \.isWhitespace),
              !text.hasPrefix(":"), !text.hasPrefix("@"),
              !text.hasSuffix(":"), !text.hasSuffix("@"), !text.hasSuffix("/") else { return nil }

        // A colon before the last slash is a registry port, not a tag
        let nameStart = text.lastIndex(of: "/").map { text.index(after: $0) } ?? text.startIndex

        if text.contains("@") {
            image = text
            tag   = nil
        } else if let colon = text[nameStart...].lastIndex(of: ":") {
            image = String(text[..<colon])
            tag   = String(text[text.index(after: colon)...])
        } else {
            image = text
            tag   = "latest"    // without a tag the Engine API pulls every tag
        }
    }

    var pullQuery: String {
        let query = "fromImage=\(Self.encode(image))"
        guard let tag else { return query }
        return query + "&tag=\(Self.encode(tag))"
    }

    private static func encode(_ value: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~/:@"))
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }
}
