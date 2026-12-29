import Testing
@testable import DocMonitor

struct ComposeServiceTests {

    @Test func usesTheChosenFileOnly() {
        let arguments = ComposeService.arguments(["up", "-d"], filePath: "/src/compose.full.yaml") { _ in true }
        #expect(arguments == ["compose", "-f", "/src/compose.full.yaml", "up", "-d"])
    }

    @Test func keepsTheOverrideOfADefaultFile() {
        let existing: Set<String> = ["/src/compose.override.yaml", "/src/docker-compose.override.yml"]
        let arguments = ComposeService.arguments(["down"], filePath: "/src/compose.yaml") { existing.contains($0) }
        #expect(arguments == ["compose", "-f", "/src/compose.yaml", "-f", "/src/compose.override.yaml", "down"])
    }

    @Test func addsNoOverrideWhenThereIsNone() {
        let arguments = ComposeService.arguments(["down"], filePath: "/src/docker-compose.yml") { _ in false }
        #expect(arguments == ["compose", "-f", "/src/docker-compose.yml", "down"])
    }

    @Test func summarizesTheEndOfTheErrorOutput() {
        let output = " Network src Creating\n Network src Created\n\n Container db Starting\nError: port is already allocated\n"
        #expect(ComposeService.errorSummary(output) == "Network src Created\nContainer db Starting\nError: port is already allocated")
    }
}
