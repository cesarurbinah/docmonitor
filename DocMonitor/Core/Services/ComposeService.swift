import Foundation
import AppKit

nonisolated final class ComposeService: Sendable {

    static let shared = ComposeService()

    // Names `docker compose` discovers on its own, in its order of preference
    private static let defaultFileNames  = ["compose.yaml", "compose.yml", "docker-compose.yml", "docker-compose.yaml"]
    private static let overrideFileNames = [
        "compose.override.yml", "compose.override.yaml",
        "docker-compose.override.yml", "docker-compose.override.yaml",
    ]

    // Every profile, so no profiled container is left running behind
    static let downCommand = ["--profile", "*", "down"]

    static func upCommand(allProfiles: Bool) -> [String] {
        (allProfiles ? ["--profile", "*"] : []) + ["up", "-d"]
    }

    func up(project: DockerComposeProject, allProfiles: Bool) throws {
        try runCompose(Self.upCommand(allProfiles: allProfiles), filePath: project.filePath)
    }

    func down(project: DockerComposeProject) throws {
        try runCompose(Self.downCommand, filePath: project.filePath)
    }

    // The name Compose really uses (COMPOSE_PROJECT_NAME, `name:` or the folder); nil if the file is invalid
    func projectName(for project: DockerComposeProject) -> String? {
        guard let output = try? runCompose(["config", "--format", "json"], filePath: project.filePath) else {
            return nil
        }
        return Self.projectName(fromConfig: output)
    }

    static func projectName(fromConfig output: Data) -> String? {
        (try? JSONDecoder().decode(ProjectConfig.self, from: output))?.name
    }

    private nonisolated struct ProjectConfig: Decodable {
        let name: String
    }

    // Without -f, Compose picks a default-named file instead of the chosen one. With -f it stops
    // loading overrides, so a default-named file gets its override added back, as the CLI would
    static func arguments(
        _ command: [String],
        filePath: String,
        fileExists: (String) -> Bool = { FileManager.default.fileExists(atPath: $0) }
    ) -> [String] {
        let file      = URL(fileURLWithPath: filePath)
        let directory = file.deletingLastPathComponent()
        var files     = [filePath]

        if defaultFileNames.contains(file.lastPathComponent),
           let override = overrideFileNames.map({ directory.appendingPathComponent($0).path }).first(where: fileExists) {
            files.append(override)
        }
        return ["compose"] + files.flatMap { ["-f", $0] } + command
    }

    // Compose writes progress and errors to stderr; the cause is at the end
    static func errorSummary(_ output: String) -> String {
        output
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .suffix(3)
            .joined(separator: "\n")
    }

    @discardableResult
    private func runCompose(_ command: [String], filePath: String) throws -> Data {
        let process = Process()
        let outPipe = Pipe()
        let errPipe = Pipe()

        process.executableURL       = URL(fileURLWithPath: DockerCLILocator.executablePath)
        process.arguments           = Self.arguments(command, filePath: filePath)
        process.currentDirectoryURL = URL(fileURLWithPath: filePath).deletingLastPathComponent()
        process.standardOutput      = outPipe
        process.standardError       = errPipe

        // Provide a clean environment with required PATH
        process.environment = [
            "PATH": "/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin:/opt/homebrew/sbin:/Applications/Docker.app/Contents/Resources/bin",
            "HOME": FileManager.default.homeDirectoryForCurrentUser.path,
            "DOCKER_HOST": DockerEnvironment.dockerHost,
        ]

        try process.run()

        var outputData = Data()
        var errorData  = Data()

        let outputDone = DispatchSemaphore(value: 0)
        DispatchQueue.global(qos: .userInitiated).async {
            outputData = outPipe.fileHandleForReading.readDataToEndOfFile()
            outputDone.signal()
        }

        let errorDone = DispatchSemaphore(value: 0)
        DispatchQueue.global(qos: .userInitiated).async {
            errorData = errPipe.fileHandleForReading.readDataToEndOfFile()
            errorDone.signal()
        }

        process.waitUntilExit()
        outputDone.wait()
        errorDone.wait()

        // If exit code is non-zero, surface the stderr message
        if process.terminationStatus != 0 {
            let summary = Self.errorSummary(String(decoding: errorData, as: UTF8.self))
            throw ComposeError.commandFailed(
                summary.isEmpty ? "docker compose exited with code \(process.terminationStatus)" : summary
            )
        }

        return outputData
    }
}

nonisolated enum ComposeError: Error, LocalizedError {
    case commandFailed(String)

    var errorDescription: String? {
        switch self {
        case .commandFailed(let msg): return msg
        }
    }
}
