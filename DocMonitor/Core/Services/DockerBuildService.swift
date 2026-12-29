import Foundation

nonisolated struct DockerBuildService {

    func build(imageName: String, contextPath: String, onOutput: @escaping @MainActor (String) -> Void) async throws {
        try await runBlocking {
            try Self.runBuild(imageName: imageName, contextPath: contextPath, onOutput: onOutput)
        }
    }

    private static func runBuild(imageName: String, contextPath: String, onOutput: @escaping @MainActor (String) -> Void) throws {
        let process = Process()
        let pipe    = Pipe()

        process.executableURL  = URL(fileURLWithPath: DockerCLILocator.executablePath)
        process.arguments      = ["build", "-t", imageName, contextPath]
        process.standardOutput = pipe
        process.standardError  = pipe

        var env     = ProcessInfo.processInfo.environment
        env["PATH"] = [
            "/usr/local/bin",
            "/usr/bin",
            "/bin",
            "/usr/sbin",
            "/sbin",
            "/opt/homebrew/bin",
            "/opt/homebrew/sbin",
            "/Applications/Docker.app/Contents/Resources/bin"
        ].joined(separator: ":")
        
        env["DOCKER_HOST"] = DockerEnvironment.dockerHost
        process.environment = env

        try process.run()

        var lines = LineBuffer()
        while true {
            // Blocks until there is output; empty means the pipe is closed and fully drained
            let data = pipe.fileHandleForReading.availableData
            guard !data.isEmpty else { break }

            if let text = lines.append(data) {
                deliver(text, to: onOutput)
                Thread.sleep(forTimeInterval: 0.1)    // batch output instead of flooding the UI
            }
        }
        deliver(lines.flush(), to: onOutput)
        process.waitUntilExit()

        if process.terminationStatus != 0 {
            throw DockerError.requestFailed("Build exited with code \(process.terminationStatus)")
        }
    }
    
    // The main queue is FIFO, so output arrives in order and before `build` returns
    private static func deliver(_ text: String, to onOutput: @escaping @MainActor (String) -> Void) {
        guard !text.isEmpty else { return }
        DispatchQueue.main.async {
            MainActor.assumeIsolated { onOutput(text) }
        }
    }

    func dockerfileExists(at path: String) -> Bool {
        let url = URL(fileURLWithPath: path).appendingPathComponent("Dockerfile")
        return FileManager.default.fileExists(atPath: url.path)
    }
}
