import Foundation

final class UndoRedoStore {
    private var undoStack: [PandaProject] = []
    private var redoStack: [PandaProject] = []
    private let limit = 60

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    func register(_ project: PandaProject) {
        undoStack.append(project)
        if undoStack.count > limit {
            undoStack.removeFirst()
        }
        redoStack.removeAll()
    }

    func undo(current: PandaProject) -> PandaProject? {
        guard let previous = undoStack.popLast() else {
            return nil
        }
        redoStack.append(current)
        return previous
    }

    func redo(current: PandaProject) -> PandaProject? {
        guard let next = redoStack.popLast() else {
            return nil
        }
        undoStack.append(current)
        return next
    }

    func reset() {
        undoStack.removeAll()
        redoStack.removeAll()
    }
}
