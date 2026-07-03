import AppKit
import SwiftUI

@MainActor
final class WindowCoordinator: ObservableObject {
    @Published private(set) var isDisplayWindowOpen = false
    @Published private(set) var isStageWindowOpen = false

    private var displayWindow: NSWindow?
    private var stageWindow: NSWindow?
    private var displayWindowDelegate: WindowCloseObserver?
    private var stageWindowDelegate: WindowCloseObserver?

    func toggleDisplayWindow(store: WorkspaceStore, appearance: AppAppearance) {
        if isDisplayWindowOpen {
            closeDisplayWindow()
        } else {
            openDisplayWindow(store: store, appearance: appearance)
        }
    }

    func toggleStageWindow(store: WorkspaceStore, appearance: AppAppearance) {
        if isStageWindowOpen {
            closeStageWindow()
        } else {
            openStageWindow(store: store, appearance: appearance)
        }
    }

    func openDisplayWindow(store: WorkspaceStore, appearance: AppAppearance) {
        if let displayWindow {
            displayWindow.makeKeyAndOrderFront(nil)
            isDisplayWindowOpen = true
            return
        }

        let screen = NSScreen.screens.dropFirst().first ?? NSScreen.main
        let frame = screen?.frame ?? NSRect(x: 120, y: 120, width: 1280, height: 720)
        let window = NSWindow(
            contentRect: frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.title = "PandaSlides Display"
        window.backgroundColor = .black
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenPrimary]
        window.isReleasedWhenClosed = false
        window.level = .normal
        window.appearance = appearance.nsAppearance
        window.contentViewController = NSHostingController(
            rootView: DisplayOutputView()
                .environmentObject(store)
        )
        let delegate = WindowCloseObserver { [weak self] in
            self?.displayWindow = nil
            self?.displayWindowDelegate = nil
            self?.isDisplayWindowOpen = false
        }
        displayWindowDelegate = delegate
        window.delegate = delegate
        window.setFrame(frame, display: true)
        window.makeKeyAndOrderFront(nil)
        displayWindow = window
        isDisplayWindowOpen = true
    }

    func openStageWindow(store: WorkspaceStore, appearance: AppAppearance) {
        if let stageWindow {
            stageWindow.makeKeyAndOrderFront(nil)
            isStageWindowOpen = true
            return
        }

        let frame = NSRect(x: 180, y: 160, width: 1180, height: 720)
        let window = NSWindow(
            contentRect: frame,
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "PandaSlides Stage"
        window.minSize = NSSize(width: 900, height: 540)
        window.isReleasedWhenClosed = false
        window.appearance = appearance.nsAppearance
        window.contentViewController = NSHostingController(
            rootView: StageOutputView()
                .environmentObject(store)
        )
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
        displayWindow?.appearance = appearance.nsAppearance
        stageWindow?.appearance = appearance.nsAppearance
        NSApp.appearance = appearance.nsAppearance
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
