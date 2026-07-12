import AppKit
import SwiftUI

/// Owns the display and stage monitor windows and tracks the main window
/// so key handling and titlebar state can reach it.
@MainActor
final class WindowCoordinator: ObservableObject {
    @Published private(set) var isDisplayWindowOpen = false
    @Published private(set) var isStageWindowOpen = false

    private(set) weak var mainWindow: NSWindow?
    private var displayWindow: NSWindow?
    private var stageWindow: NSWindow?
    private var displayWindowDelegate: WindowCloseObserver?
    private var stageWindowDelegate: WindowCloseObserver?

    var appearance: AppAppearance {
        AppAppearance(rawValue: UserDefaults.standard.string(forKey: "appAppearance") ?? "") ?? .system
    }

    func adoptMainWindow(_ window: NSWindow?) {
        guard let window, window !== mainWindow else {
            return
        }
        mainWindow = window
    }

    /// True when `window` is one where bare transport keys should work.
    func isOperatorWindow(_ window: NSWindow?) -> Bool {
        guard let window else {
            return false
        }
        return window === mainWindow || window === stageWindow
    }

    func toggleDisplayWindow(store: WorkspaceStore) {
        if isDisplayWindowOpen {
            closeDisplayWindow()
        } else {
            openDisplayWindow(store: store)
        }
    }

    func toggleStageWindow(store: WorkspaceStore) {
        if isStageWindowOpen {
            closeStageWindow()
        } else {
            openStageWindow(store: store)
        }
    }

    /// Opens the audience output. With a second screen attached it fills that
    /// screen edge to edge; on a single-screen setup it opens as a floating
    /// resizable preview so the operator UI stays reachable.
    func openDisplayWindow(store: WorkspaceStore) {
        if let displayWindow {
            displayWindow.makeKeyAndOrderFront(nil)
            isDisplayWindowOpen = true
            return
        }

        let externalScreen = NSScreen.screens.first { $0 !== NSScreen.main }
        let window: NSWindow

        if let externalScreen {
            window = NSWindow(
                contentRect: externalScreen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            window.level = .mainMenu + 1
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        } else {
            window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 960, height: 540),
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            window.contentAspectRatio = NSSize(width: 16, height: 9)
            window.minSize = NSSize(width: 480, height: 297)
        }

        window.title = "PandaSlides Display"
        window.backgroundColor = .black
        window.isReleasedWhenClosed = false
        window.contentViewController = NSHostingController(
            rootView: DisplayOutputView()
                .environmentObject(store)
        )
        // Size after setting the controller: AppKit otherwise shrinks the
        // window to the SwiftUI content's fitting size.
        if let externalScreen {
            window.setFrame(externalScreen.frame, display: true)
        } else {
            window.setContentSize(NSSize(width: 960, height: 540))
            window.center()
        }
        let delegate = WindowCloseObserver { [weak self] in
            self?.displayWindow = nil
            self?.displayWindowDelegate = nil
            self?.isDisplayWindowOpen = false
        }
        displayWindowDelegate = delegate
        window.delegate = delegate
        window.orderFront(nil)
        displayWindow = window
        isDisplayWindowOpen = true
    }

    func openStageWindow(store: WorkspaceStore) {
        if let stageWindow {
            stageWindow.makeKeyAndOrderFront(nil)
            isStageWindowOpen = true
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 180, y: 160, width: 1180, height: 720),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "PandaSlides Stage Monitor"
        window.minSize = NSSize(width: 860, height: 520)
        window.isReleasedWhenClosed = false
        window.appearance = appearance.nsAppearance
        window.contentViewController = NSHostingController(
            rootView: StageOutputView()
                .environmentObject(store)
        )
        window.setContentSize(NSSize(width: 1180, height: 720))
        window.center()
        let delegate = WindowCloseObserver { [weak self] in
            self?.stageWindow = nil
            self?.stageWindowDelegate = nil
            self?.isStageWindowOpen = false
        }
        stageWindowDelegate = delegate
        window.delegate = delegate
        window.makeKeyAndOrderFront(nil)
        stageWindow = window
        isStageWindowOpen = true
    }

    func closeDisplayWindow() {
        displayWindow?.close()
        displayWindow = nil
        displayWindowDelegate = nil
        isDisplayWindowOpen = false
    }

    func closeStageWindow() {
        stageWindow?.close()
        stageWindow = nil
        stageWindowDelegate = nil
        isStageWindowOpen = false
    }

    func updateAppearance(_ appearance: AppAppearance) {
        NSApp.appearance = appearance.nsAppearance
        stageWindow?.appearance = appearance.nsAppearance
    }
}

private final class WindowCloseObserver: NSObject, NSWindowDelegate {
    private let onClose: () -> Void

    init(onClose: @escaping () -> Void) {
        self.onClose = onClose
    }

    func windowWillClose(_ notification: Notification) {
        onClose()
    }
}

/// Hands the hosting NSWindow to SwiftUI content once it exists.
struct WindowAccessor: NSViewRepresentable {
    var onWindow: @MainActor (NSWindow?) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            onWindow(view.window)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            onWindow(nsView.window)
        }
    }
}
