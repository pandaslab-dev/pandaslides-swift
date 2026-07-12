import SwiftUI

/// The main window: rundown sidebar, slide canvas, inspector, and the
/// transport bar pinned along the bottom.
struct OperatorView: View {
    @EnvironmentObject private var store: WorkspaceStore
    @EnvironmentObject private var windows: WindowCoordinator
    @AppStorage("inspectorVisible") private var isInspectorPresented = true

    var body: some View {
        VStack(spacing: 0) {
            NavigationSplitView {
                RundownView()
                    .navigationSplitViewColumnWidth(min: 248, ideal: 292, max: 400)
            } detail: {
                DesignCanvasView()
                    .inspector(isPresented: $isInspectorPresented) {
                        InspectorView()
                            .inspectorColumnWidth(min: 290, ideal: 324, max: 420)
                    }
            }

            TransportView()
        }
        .navigationTitle(Binding(
            get: { store.project.name },
            set: { store.updateProjectName($0) }
        ))
        .navigationSubtitle(store.currentFileURL?.lastPathComponent ?? "Not saved yet")
        .toolbar {
            toolbarContent
        }
        .frame(minWidth: 1080, minHeight: 700)
        .background(WindowAccessor { window in
            windows.adoptMainWindow(window)
        })
        .onChange(of: store.hasUnsavedChanges) { _, dirty in
            windows.mainWindow?.isDocumentEdited = dirty
        }
        .onChange(of: store.currentFileURL) { _, url in
            windows.mainWindow?.representedURL = url
        }
        .sheet(isPresented: $store.isStartPanelPresented) {
            StartPanelView()
        }
        .sheet(isPresented: $store.isSongImportPresented) {
            SongImportSheet()
        }
        .alert(
            "Save changes to \u{201C}\(store.project.name)\u{201D}?",
            isPresented: Binding(
                get: { store.pendingAction != nil },
                set: { if !$0 { store.pendingAction = nil } }
            )
        ) {
            Button("Save") { store.confirmPendingActionSaving() }
            Button("Don\u{2019}t Save", role: .destructive) { store.confirmPendingActionDiscarding() }
            Button("Cancel", role: .cancel) { store.pendingAction = nil }
        } message: {
            Text("Your changes will be lost if you don\u{2019}t save them.")
        }
        .alert("PandaSlides", isPresented: Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { store.errorMessage = nil }
        } message: {
            Text(store.errorMessage ?? "")
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup {
            Menu {
                Button("Text", systemImage: "textformat") { store.addTextLayer() }
                Button("Lyric", systemImage: "music.note") { store.addTextLayer(kind: .songLyricText) }
                Button("Scripture", systemImage: "text.quote") { store.addTextLayer(kind: .scriptureText) }
                Button("Shape", systemImage: "rectangle") { store.addShapeLayer() }
                Button("Lower Third", systemImage: "rectangle.bottomthird.inset.filled") { store.addLowerThirdLayer() }
                Button("Image\u{2026}", systemImage: "photo") { store.addImageLayerWithPanel() }
                Divider()
                Button("Background Image\u{2026}", systemImage: "photo.on.rectangle") { store.setBackgroundImageWithPanel() }
            } label: {
                Label("Insert", systemImage: "plus")
            }
            .disabled(store.selectedSlide == nil)
            .help("Insert a layer on the current slide")
        }

        ToolbarItemGroup {
            OutputModeBadge(mode: store.outputMode)

            Button {
                windows.toggleDisplayWindow(store: store)
            } label: {
                Label("Display", systemImage: windows.isDisplayWindowOpen ? "tv.fill" : "tv")
            }
            .help(windows.isDisplayWindowOpen ? "Close the display window" : "Open the display window")

            Button {
                windows.toggleStageWindow(store: store)
            } label: {
                Label("Stage Monitor", systemImage: windows.isStageWindowOpen ? "person.crop.rectangle.fill" : "person.crop.rectangle")
            }
            .help(windows.isStageWindowOpen ? "Close the stage monitor" : "Open the stage monitor")

            Button {
                isInspectorPresented.toggle()
            } label: {
                Label("Inspector", systemImage: "sidebar.trailing")
            }
            .help(isInspectorPresented ? "Hide the inspector" : "Show the inspector")
        }
    }
}

/// Compact pill showing what the audience currently sees.
struct OutputModeBadge: View {
    var mode: OutputMode

    var body: some View {
        Text(mode.title.uppercased())
            .font(.system(size: 10, weight: .heavy))
            .kerning(0.6)
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color, in: Capsule())
            .help("Current output state")
    }

    private var color: Color {
        switch mode {
        case .live: PandaColor.live
        case .blackout: PandaColor.blackout
        case .logo: PandaColor.amber
        }
    }
}
