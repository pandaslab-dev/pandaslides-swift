import AppKit
import SwiftUI

/// Handles bare-key operator shortcuts (Space, Return, arrows, B, L, Escape)
/// through a local event monitor instead of menu key equivalents, so they
/// work from the main and stage windows but never steal keystrokes from
/// text fields, sheets, or panels.
@MainActor
final class TransportKeyMonitor {
    private var monitor: Any?

    func install(store: WorkspaceStore, windows: WindowCoordinator) {
        guard monitor == nil else {
            return
        }

        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak store, weak windows] event in
            guard let store, let windows,
                  Self.shouldHandle(event: event, windows: windows) else {
                return event
            }
            return Self.handle(event: event, store: store) ? nil : event
        }
    }

    func remove() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
    }

    private static func shouldHandle(event: NSEvent, windows: WindowCoordinator) -> Bool {
        // Only plain keys; leave every modifier combination to the menus.
        guard event.modifierFlags.intersection([.command, .option, .control, .shift]).isEmpty else {
            return false
        }
        guard let window = event.window,
              windows.isOperatorWindow(window),
              window.attachedSheet == nil else {
            return false
        }
        // Never interfere while the user is typing.
        if window.firstResponder is NSText || window.firstResponder is NSTextView {
            return false
        }
        return true
    }

    /// Returns true when the key was consumed.
    private static func handle(event: NSEvent, store: WorkspaceStore) -> Bool {
        switch event.keyCode {
        case 49, 36, 76: // Space, Return, keypad Enter
            store.goLive()
        case 123: // Left arrow
            store.previousLive()
        case 124: // Right arrow
            store.nextLive()
        case 126: // Up arrow
            store.queuePrevious()
        case 125: // Down arrow
            store.queueNext()
        case 53: // Escape
            guard store.selectedElementID != nil else {
                return false
            }
            store.selectElement(nil)
        default:
            switch event.charactersIgnoringModifiers?.lowercased() {
            case "b":
                store.toggleBlackout()
            case "l":
                store.toggleLogo()
            default:
                return false
            }
        }
        return true
    }
}
