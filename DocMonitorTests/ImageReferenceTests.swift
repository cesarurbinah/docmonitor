import Testing
@testable import DocMonitor

struct ImageReferenceTests {

    @Test func splitsImageAndTag() {
        let cases: [(String, String, String?)] = [
            ("nginx", "nginx", "latest"),
            ("  redis  ", "redis", "latest"),
            ("nginx:alpine", "nginx", "alpine"),
            ("localhost:5000/app", "localhost:5000/app", "latest"),
            ("localhost:5000/app:1.2", "localhost:5000/app", "1.2"),
            ("nginx@sha256:abc", "nginx@sha256:abc", nil),
        ]
        for (input, image, tag) in cases {
            #expect(ImageReference(input)?.image == image, "\(input)")
            #expect(ImageReference(input)?.tag == tag, "\(input)")
        }
    }

    @Test func rejectsMalformedReferences() {
        for input in ["", "   ", "nginx:", ":latest", "repo/", "two words", "@sha256:abc", "nginx@"] {
            #expect(ImageReference(input)?.image == nil, "\(input)")
        }
    }

    @Test func encodesQueryDelimiters() {
        #expect(ImageReference("nginx")?.pullQuery == "fromImage=nginx&tag=latest")
        #expect(ImageReference("a&b=c")?.pullQuery == "fromImage=a%26b%3Dc&tag=latest")
    }
}
