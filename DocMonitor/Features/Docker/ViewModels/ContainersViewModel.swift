import Foundation
import SwiftUI

@Observable
class ContainersViewModel {

    var containers: [DockerContainer] = []
    var error: String?
    
    // Image IDs backing at least one container — used to lock delete on the image side
    var imageIdsInUse: Set<String> {
        Set(containers.map { $0.imageId })
    }

    private let actionErrors = ActionErrorStore.shared
    private let dockerClient    = DockerClient.shared
    private let terminalService = TerminalService()

    @MainActor
    func refresh() async {
        do {
            let fetched = try await dockerClient.fetchContainers()
            withAnimation(.spring(duration: 0.35, bounce: 0.15)) {
                containers = fetched
            }
            error = nil
        } catch {
            self.error = error.localizedDescription
            withAnimation(.spring(duration: 0.35, bounce: 0.15)) {
                containers = []
            }
        }
    }

    @MainActor
    func toggle(_ container: DockerContainer) async {
        actionErrors.message = nil
        do {
            if container.isRunning {
                try await dockerClient.stopContainer(id: container.id)
            } else {
                try await dockerClient.startContainer(id: container.id)
            }
            try? await Task.sleep(nanoseconds: DockerSettleDelay.containerStateChange)
            await refresh()
        } catch {
            actionErrors.message = error.localizedDescription
        }
    }
    
    @MainActor
    func delete(_ container: DockerContainer) async {
        actionErrors.message = nil
        do {
            try await dockerClient.deleteContainer(id: container.id)
            try? await Task.sleep(nanoseconds: DockerSettleDelay.listMutation)
            await refresh()
        } catch {
            actionErrors.message = error.localizedDescription
        }
    }
    
    @MainActor
    func createContainer(
        name: String,
        imageName: String,
        portBindings: [String],
        envVars: [String],
        restartPolicy: String
    ) async -> (success: Bool, validationError: String?) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)

        guard !trimmed.isEmpty else {
            return (false, "Container name cannot be empty")
        }

        guard !containerNameExists(trimmed) else {
            return (false, "A container named '\(trimmed)' already exists")
        }

        actionErrors.message = nil
        do {
            try await dockerClient.createContainer(
                name: trimmed,
                imageName: imageName,
                portBindings: portBindings,
                envVars: envVars,
                restartPolicy: restartPolicy
            )
            try? await Task.sleep(nanoseconds: DockerSettleDelay.listMutation)
            await refresh()
            return (true, nil)
        } catch {
            actionErrors.message = error.localizedDescription
            return (false, nil)
        }
    }
    
    @MainActor
    func openTerminal(for container: DockerContainer) {
        actionErrors.message = nil
        do {
            try terminalService.openShell(containerName: container.displayName)
        } catch {
            actionErrors.message = error.localizedDescription
        }
    }
    
    private func containerNameExists(_ name: String) -> Bool {
        let target = name.trimmingCharacters(in: .whitespaces).lowercased()
        return containers.contains { $0.displayName.lowercased() == target }
    }
}
