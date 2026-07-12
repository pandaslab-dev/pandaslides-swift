import SwiftUI

/// App menus. Live-operation bare keys (Space, arrows, B, L) are handled by
/// TransportKeyMonitor; menu items carry ⌘-based equivalents so they never
/// swallow keystrokes while the user is typing in a text field.
struct PandaCommands: Commands {
    @ObservedObject var store: WorkspaceStore
    @ObservedObject var windows: WindowCoordinator
    @AppStorage("inspectorVisible") private var isInspectorPresented = true

    var body: some Commands {
        SidebarCommands()

        CommandGroup(replacing: .newItem) {
            Button("New Project\u{2026}") {
                store.isStartPanelPresented = true
            }
            .keyboardShortcut("n", modifiers: .command)

            Button("Open\u{2026}") {
                store.request(.openPanel)
            }
            .keyboardShortcut("o", modifiers: .command)

            Menu("Open Recent") {
                ForEach(store.recentProjects) { recent in
                    Button(recent.name) {
                        store.request(.open(recent.url))
                    }
                }
                if !store.recentProjects.isEmpty {
                    Divider()
                    Button("Clear Menu") {
                        store.clearRecentProjects()
                    }
                }
            }
        }

        CommandGroup(replacing: .saveItem) {
            Button("Save") {
                store.saveProject()
            }
            .keyboardShortcut("s", modifiers: .command)

            Button("Save As\u{2026}") {
                store.saveProjectAs()
            }
            .keyboardShortcut("s", modifiers: [.command, .shift])
        }

        CommandGroup(replacing: .undoRedo) {
            Button("Undo") {
                store.undo()
            }
            .keyboardShortcut("z", modifiers: .command)
            .disabled(!store.canUndo)

            Button("Redo") {
                store.redo()
            }
            .keyboardShortcut("z", modifiers: [.command, .shift])
            .disabled(!store.canRedo)
        }

        CommandMenu("Slide") {
            Button("New Slide") {
                store.addSlide()
            }
            .keyboardShortcut("n", modifiers: [.command, .shift])

            Button("New Section") {
                store.addServiceItem()
            }
            .keyboardShortcut("n", modifiers: [.command, .option])

            Button("Import Song Lyrics\u{2026}") {
                store.isSongImportPresented = true
            }
            .keyboardShortcut("i", modifiers: [.command, .shift])

            Divider()

            Button("Duplicate Slide") {
                store.duplicateSlide()
            }
            .keyboardShortcut("d", modifiers: .command)
            .disabled(store.selectedSlideID == nil)

            Button("Delete Slide") {
                store.deleteSlide()
            }
            .keyboardShortcut(.delete, modifiers: .command)
            .disabled(store.selectedSlideID == nil)

            Divider()

            Button("Move Slide Up") {
                store.moveSlide(delta: -1)
            }
            .keyboardShortcut(.upArrow, modifiers: [.command, .control])
            .disabled(store.selectedSlideID == nil)

            Button("Move Slide Down") {
                store.moveSlide(delta: 1)
            }
            .keyboardShortcut(.downArrow, modifiers: [.command, .control])
            .disabled(store.selectedSlideID == nil)
        }

        CommandMenu("Layer") {
            Button("Add Text") {
                store.addTextLayer()
            }
            .keyboardShortcut("t", modifiers: .command)

            Button("Add Lyric") {
                store.addTextLayer(kind: .songLyricText)
            }

            Button("Add Scripture") {
                store.addTextLayer(kind: .scriptureText)
            }

            Button("Add Shape") {
                store.addShapeLayer()
            }

            Button("Add Lower Third") {
                store.addLowerThirdLayer()
            }

            Button("Add Image\u{2026}") {
                store.addImageLayerWithPanel()
            }

            Divider()

            Button("Duplicate Layer") {
                store.duplicateSelectedElement()
            }
            .keyboardShortcut("d", modifiers: [.command, .control])
            .disabled(store.selectedElementID == nil)

            Button("Delete Layer") {
                store.deleteSelectedElement()
            }
            .keyboardShortcut(.delete, modifiers: [.command, .shift])
            .disabled(store.selectedElementID == nil)

            Divider()

            Button("Bring Forward") {
                store.moveSelectedElement(forward: true)
            }
            .keyboardShortcut("]", modifiers: .command)
            .disabled(store.selectedElementID == nil)

            Button("Send Backward") {
                store.moveSelectedElement(forward: false)
            }
            .keyboardShortcut("[", modifiers: .command)
            .disabled(store.selectedElementID == nil)
        }

        CommandMenu("Transport") {
            Button("Go Live") {
                store.goLive()
            }
            .keyboardShortcut(.return, modifiers: .command)

            Divider()

            Button("Next Live Slide") {
                store.nextLive()
            }
            .keyboardShortcut(.rightArrow, modifiers: .command)

            Button("Previous Live Slide") {
                store.previousLive()
            }
            .keyboardShortcut(.leftArrow, modifiers: .command)

            Button("Queue Next") {
                store.queueNext()
            }
            .keyboardShortcut(.downArrow, modifiers: .command)

            Button("Queue Previous") {
                store.queuePrevious()
            }
            .keyboardShortcut(.upArrow, modifiers: .command)

            Divider()

            Button(store.outputMode == .blackout ? "End Blackout" : "Blackout") {
                store.toggleBlackout()
            }
            .keyboardShortcut("b", modifiers: [.command, .shift])

            Button(store.outputMode == .logo ? "Hide Logo" : "Show Logo") {
                store.toggleLogo()
            }
            .keyboardShortcut("l", modifiers: [.command, .shift])
        }

        CommandMenu("Output") {
            Button(windows.isDisplayWindowOpen ? "Close Display Window" : "Open Display Window") {
                windows.toggleDisplayWindow(store: store)
            }
            .keyboardShortcut("d", modifiers: [.command, .shift])

            Button(windows.isStageWindowOpen ? "Close Stage Monitor" : "Open Stage Monitor") {
                windows.toggleStageWindow(store: store)
            }
            .keyboardShortcut("m", modifiers: [.command, .shift])
        }

        CommandGroup(after: .sidebar) {
            Button(isInspectorPresented ? "Hide Inspector" : "Show Inspector") {
                isInspectorPresented.toggle()
            }
            .keyboardShortcut("i", modifiers: [.command, .option])
        }
    }
}
