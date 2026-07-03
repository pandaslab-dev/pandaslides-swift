import SwiftUI

struct PandaCommands: Commands {
    @ObservedObject var store: WorkspaceStore
    @ObservedObject var windows: WindowCoordinator
    @AppStorage("appAppearance") private var appAppearanceRaw = AppAppearance.system.rawValue

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Project...") {
                store.showStartPanel()
            }
            .keyboardShortcut("n", modifiers: .command)

            Button("New Blank Project") {
                store.newBlankProject()
            }

            Button("New Sunday Service") {
                store.newSundayServiceProject()
            }
        }

        CommandGroup(replacing: .saveItem) {
            Button("Open...") {
                store.openProjectWithPanel()
            }
            .keyboardShortcut("o", modifiers: .command)

            Button("Save") {
                store.saveProject()
            }
            .keyboardShortcut("s", modifiers: .command)

            Button("Save As...") {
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

        CommandMenu("Transport") {
            Button("Go Live") {
                store.goLive()
            }
            .keyboardShortcut(.space, modifiers: [])

            Button("Go Live") {
                store.goLive()
            }
            .keyboardShortcut(.return, modifiers: [])

            Divider()

            Button("Next Live Slide") {
                store.nextLive()
            }
            .keyboardShortcut(.rightArrow, modifiers: [])

            Button("Previous Live Slide") {
                store.previousLive()
            }
            .keyboardShortcut(.leftArrow, modifiers: [])

            Button("Queue Next") {
                store.queueNext()
            }
            .keyboardShortcut(.downArrow, modifiers: [])

            Button("Queue Previous") {
                store.queuePrevious()
            }
            .keyboardShortcut(.upArrow, modifiers: [])

            Divider()

            Button("Toggle Blackout") {
                store.toggleBlackout()
            }
            .keyboardShortcut("b", modifiers: [])

            Button("Toggle Logo") {
                store.toggleLogo()
            }
            .keyboardShortcut("l", modifiers: [])
        }

        CommandMenu("Output") {
            Button(windows.isDisplayWindowOpen ? "Close Display Window" : "Open Display Window") {
                windows.toggleDisplayWindow(store: store, appearance: appearance)
            }

            Button(windows.isStageWindowOpen ? "Close Monitor Window" : "Open Monitor Window") {
                windows.toggleStageWindow(store: store, appearance: appearance)
            }
        }
    }

    private var appearance: AppAppearance {
        AppAppearance(rawValue: appAppearanceRaw) ?? .system
    }
}
