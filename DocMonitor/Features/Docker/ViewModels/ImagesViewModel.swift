import Foundation

@Observable
class ImagesViewModel {

    var images: [DockerImage] = []
    var error: String?
    
    var pullProgress: String = ""
    var isPulling: Bool      = false
    var pullSuccess: Bool    = false

    private let actionErrors = ActionErrorStore.shared
    private let dockerClient = DockerClient.shared

    @MainActor
    func refresh() async {
        do {
            let all = try await dockerClient.fetchImages()
            let showUntagged = UserDefaults.standard.bool(forKey: PreferenceKey.showUntaggedImages)
            images = showUntagged ? all : all.filter { !$0.isUntagged }
            error = nil
        } catch {
            self.error = error.localizedDescription
            images     = []
        }
    }
    
    @MainActor
    func pull(name: String) async {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        isPulling    = true
        pullProgress = "Connecting..."
        pullSuccess  = false
        actionErrors.message = nil

        do {
            try await dockerClient.pullImage(name: name) { [weak self] message in
                self?.pullProgress = message
            }
            pullProgress = "Done"
            try? await Task.sleep(nanoseconds: DockerSettleDelay.pullDoneMessageDuration)
            pullProgress = ""
            isPulling    = false
            pullSuccess  = true
            await refresh()
        } catch {
            actionErrors.message = error.localizedDescription
            pullProgress = ""
            isPulling    = false
        }
    }

    @MainActor
    func delete(_ image: DockerImage) async {
        actionErrors.message = nil
        do {
            try await dockerClient.deleteImage(id: image.id)
            try? await Task.sleep(nanoseconds: DockerSettleDelay.listMutation)
            await refresh()
        } catch {
            actionErrors.message = error.localizedDescription
        }
    }
}
