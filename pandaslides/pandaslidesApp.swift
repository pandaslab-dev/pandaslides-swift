import AppKit
import SwiftUI

@main
struct PandaSlidesApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = WorkspaceStore(showStartPanel: true)
    @StateObject private var windows = WindowCoordinator()
    @AppStorage("appAppearance") private var appAppearanceRaw = AppAppearance.system.rawValue

    var body: some Scene {
        WindowGroup {
            OperatorView()
                .environmentObject(store)
                .environmentObject(windows)
                .onAppear {
                    appDelegate.configure(store: store, windows: windows)
                    windows.updateAppearance(appearance)
                }
                .onChange(of: appAppearanceRaw) {
                    windows.updateAppearance(appearance)
                }
        }
        .defaultSize(width: 1480, height: 920)
        .commands {
            PandaCommands(store: store, windows: windows)
        }

        Settings {
            PreferencesView()
                .environmentObject(store)
        }
    }

    private var appearance: AppAppearance {
        AppAppearance(rawValue: appAppearanceRaw) ?? .system
    }
}

/// Bridges AppKit application events: files opened from the Finder,
/// the transport key monitor, and the quit-with-unsaved-changes guard.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private weak var store: WorkspaceStore?
    private let keyMonitor = TransportKeyMonitor()
    private var pendingOpenURLs: [URL] = []

    func configure(store: WorkspaceStore, windows: WindowCoordinator) {
        guard self.store == nil else {
            return
        }
        self.store = store
        keyMonitor.install(store: store, windows: windows)
        for url in pendingOpenURLs {
            store.request(.open(url))
        }
        pendingOpenURLs.removeAll()
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard let url = urls.first else {
            return
        }
        if let store {
            store.request(.open(url))
        } else {
            pendingOpenURLs = [url]
        }
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let store, store.hasUnsavedChanges else {
            return .terminateNow
        }

        let alert = NSAlert()
        alert.messageText = "Save changes to \u{201C}\(store.project.name)\u{201D}?"
        alert.informativeText = "Your changes will be lost if you don\u{2019}t save them."
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Don\u{2019}t Save")

        switch alert.runModal() {
        case .alertFirstButtonReturn:
            return store.saveProject() ? .terminateNow : .terminateCancel
        case .alertThirdButtonReturn:
            return .terminateNow
        default:
            return .terminateCancel
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
