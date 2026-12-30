import SwiftUI
import AppKit

enum PreferenceKey {
    static let alwaysExpandImages    = "alwaysExpandImages"
    static let composeUpAllProfiles  = "composeUpAllProfiles"
    static let collapseContainersWithImages = "collapseContainersWithImages"
    static let refreshInterval       = "refreshInterval"
    static let showUntaggedImages    = "showUntaggedImages"
    static let showStoppedContainers = "showStoppedContainers"
}

enum PreferenceDefault {
    static let refreshInterval = 5
    static let showStoppedContainers = true
}

enum PreferencesPane: String, CaseIterable, Identifiable {
    case general
    case docker
    case containersImages
    case compose
    case about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general:          return "General"
        case .docker:           return "Docker"
        case .containersImages: return "Containers & Images"
        case .compose:          return "Compose"
        case .about:            return "About"
        }
    }

    var icon: String {
        switch self {
        case .general:          return "gearshape"
        case .docker:           return "shippingbox"
        case .containersImages: return "square.stack.3d.up"
        case .compose:          return "doc.text"
        case .about:            return "info.circle"
        }
    }
}

struct PreferencesView: View {

    @State private var selection: PreferencesPane? = .general
    @State private var launchVM = LaunchAtLoginViewModel()

    var body: some View {
        NavigationSplitView(columnVisibility: .constant(.all)) {
            List(selection: $selection) {
                ForEach(PreferencesPane.allCases) { pane in
                    Label {
                        Text(pane.title)
                    } icon: {
                        Image(systemName: pane.icon)
                            .font(.system(size: 14))
                    }
                    .tag(pane)
                }
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 190, max: 190)
        } detail: {
            detail(for: selection ?? .general)
                .navigationTitle((selection ?? .general).title)
        }
        .frame(width: 660, height: 420)
        .background(MoveToActiveSpace())
        .background(HideSidebarToggle())
    }

    @ViewBuilder
    private func detail(for pane: PreferencesPane) -> some View {
        switch pane {
        case .general:
            GeneralPreferencesView(launchVM: launchVM)
        case .docker:
            DockerPreferencesView()
        case .containersImages:
            ContainersImagesPreferencesView()
        case .compose:
            ComposePreferencesView()
        case .about:
            AboutPreferencesView()
        }
    }
}

struct PreferenceRow<Control: View>: View {
    let title: String
    let description: String
    @ViewBuilder let control: () -> Control

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AppFont.body)
                Text(description)
                    .font(AppFont.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            control()
        }
    }
}

private struct MoveToActiveSpace: NSViewRepresentable {

    func makeNSView(context: Context) -> NSView { SpaceConfiguringView() }
    func updateNSView(_ nsView: NSView, context: Context) {}

    private final class SpaceConfiguringView: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            window?.collectionBehavior.insert(.moveToActiveSpace)
        }
    }
}

private struct HideSidebarToggle: NSViewRepresentable {

    func makeNSView(context: Context) -> NSView { ToggleHidingView() }

    func updateNSView(_ nsView: NSView, context: Context) {
        _ = (nsView as? ToggleHidingView)?.hideToggle()
    }

    private final class ToggleHidingView: NSView {

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            Task { @MainActor [weak self] in
                for _ in 0..<20 {
                    if self?.hideToggle() == true { return }
                    try? await Task.sleep(for: .milliseconds(50))
                }
            }
        }

        func hideToggle() -> Bool {
            guard let items = window?.toolbar?.items, !items.isEmpty else { return false }
            #if DEBUG
            print("Toolbar items:", items.map(\.itemIdentifier.rawValue))
            #endif
            for item in items where item.itemIdentifier.rawValue.localizedCaseInsensitiveContains("toggleSidebar") {
                item.isHidden = true
            }
            return true
        }
    }
}
