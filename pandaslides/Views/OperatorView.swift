import SwiftUI

struct OperatorView: View {
    @EnvironmentObject private var store: WorkspaceStore
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let theme = PandaTheme.current(for: colorScheme)

        VStack(spacing: 0) {
            projectBar(theme: theme)

            HStack(spacing: 0) {
                RundownView()
                    .frame(width: 286)
                    .overlay(alignment: .trailing) {
                        Rectangle().fill(theme.separator).frame(width: 1)
                    }

                DesignCanvasView()
                    .frame(minWidth: 560, maxWidth: .infinity, maxHeight: .infinity)

                InspectorView()
                    .frame(width: 340)
                    .overlay(alignment: .leading) {
                        Rectangle().fill(theme.separator).frame(width: 1)
                    }
            }

            TransportView()
                .frame(height: 132)
        }
        .background(theme.appBackground)
        .sheet(isPresented: $store.isStartPanelPresented) {
            StartPanelView()
                .environmentObject(store)
        }
        .alert("PandaSlides", isPresented: Binding(
            get: { store.errorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    store.errorMessage = nil
                }
            }
        )) {
            Button("OK", role: .cancel) {
                store.errorMessage = nil
            }
        } message: {
            Text(store.errorMessage ?? "")
        }
    }

    private func projectBar(theme: PandaTheme) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "play.rectangle.on.rectangle")
                .foregroundStyle(theme.accent)
                .font(.system(size: 18, weight: .semibold))

            TextField("Project Name", text: Binding(
                get: { store.project.name },
                set: { store.updateProjectName($0) }
            ))
            .textFieldStyle(.plain)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(theme.primaryText)
            .frame(minWidth: 180, maxWidth: 320)

            if store.hasUnsavedChanges {
                Text("Edited")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(theme.warning)
            }

            Text(store.currentFileURL?.lastPathComponent ?? "Unsaved project")
                .font(.system(size: 11))
                .foregroundStyle(theme.mutedText)
                .lineLimit(1)

            Spacer()

            Button {
                store.showStartPanel()
            } label: {
                Label("New", systemImage: "doc.badge.plus")
            }

            Button {
                store.openProjectWithPanel()
            } label: {
                Label("Open", systemImage: "folder")
            }

            Button {
                store.saveProject()
            } label: {
                Label("Save", systemImage: "square.and.arrow.down")
            }

            outputStateBadge(theme: theme)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(theme.panelHeaderBackground)
        .overlay(alignment: .bottom) {
            Rectangle().fill(theme.separator).frame(height: 1)
        }
    }

    private func outputStateBadge(theme: PandaTheme) -> some View {
        let color: Color
        switch store.outputMode {
        case .live:
            color = theme.live
        case .blackout:
            color = theme.blackout
        case .logo:
            color = theme.accent
        }

        return Text(store.outputMode.title.uppercased())
            .font(.system(size: 10, weight: .heavy))
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(color)
            .clipShape(RoundedRectangle(cornerRadius: 5))
    }
}
