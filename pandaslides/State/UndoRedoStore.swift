import Foundation

/// Snapshot-based undo/redo for whole-project edits.
///
/// Continuous edits (typing, dragging) pass a coalescing token: consecutive
/// registrations with the same token within a short window collapse into a
/// single undo step, so undo returns to the state before the gesture or
/// typing burst began rather than replaying every keystroke.
final class UndoRedoStore {
    private var undoStack: [PandaProject] = []
    private var redoStack: [PandaProject] = []
    private var lastToken: String?
    private var lastRegisteredAt = Date.distantPast
    private let limit = 80
    private let coalescingWindow: TimeInterval = 1.6

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    /// Records `project` (the state *before* an edit) as an undo step.
    func register(_ project: PandaProject, token: String? = nil) {
        let now = Date()
        let coalesces = token != nil
            && token == lastToken
            && now.timeIntervalSince(lastRegisteredAt) < coalescingWindow
        lastToken = token
        lastRegisteredAt = now
        redoStack.removeAll()

        guard !coalesces else {
            return
        }

        undoStack.append(project)
        if undoStack.count > limit {
            undoStack.removeFirst()
        }
    }

    /// Ends the current coalescing run so the next edit starts a fresh undo step.
    func breakCoalescing() {
        lastToken = nil
    }

    func undo(current: PandaProject) -> PandaProject? {
        guard let previous = undoStack.popLast() else {
            return nil
        }
        redoStack.append(current)
        breakCoalescing()
        return previous
    }

    func redo(current: PandaProject) -> PandaProject? {
        guard let next = redoStack.popLast() else {
            return nil
        }
        undoStack.append(current)
        breakCoalescing()
        return next
    }

    func reset() {
        undoStack.removeAll()
        redoStack.removeAll()
        breakCoalescing()
    }
}
