# Running PandaSlides

PandaSlides is a native macOS app built with SwiftUI. The repo is set up as an Xcode project and does not need any API keys or external packages.

## Requirements

- macOS with Xcode installed
- Xcode with the macOS SDK that can build a macOS 15.2 target

## Run from Xcode

1. Open `pandaslides.xcodeproj`.
2. Select the `pandaslides` scheme.
3. Choose `My Mac` as the run destination.
4. Press `Cmd+R`.

If Xcode asks about signing, select your own development team or local signing option. The public project does not include my Apple development team value.

## Build from Terminal

From the repo root:

```sh
xcodebuild -project pandaslides.xcodeproj -scheme pandaslides -destination 'platform=macOS' build
```

Run tests with:

```sh
xcodebuild -project pandaslides.xcodeproj -scheme pandaslides -destination 'platform=macOS' test
```

The shared scheme runs the unit tests by default. The UI test target is kept in the project, but it is skipped in the shared scheme because macOS UI test runners are more sensitive to the current desktop/session permissions. Run the UI tests from Xcode when you want to check the interactive shell.

## App entry point

The app starts in `pandaslides/pandaslidesApp.swift`, creates the shared `WorkspaceStore`, and opens the main `OperatorView` — a `NavigationSplitView` with the rundown sidebar, the canvas, an inspector, and the transport bar. The main pieces are:

- `RundownView` for sections and slides (sidebar)
- `DesignCanvasView` for the editable slide canvas
- `InspectorView` for slide, background, and layer properties
- `TransportView` for queued/live output controls
- `WindowCoordinator` for display and stage monitor windows
- `TransportKeyMonitor` for the bare-key live shortcuts (Space, arrows, B, L)

State changes flow through `WorkspaceStore` (split across `WorkspaceStore.swift`, `+Editing`, and `+Files`); every project mutation goes through `editProject`, which snapshots undo state and repairs the selection.
