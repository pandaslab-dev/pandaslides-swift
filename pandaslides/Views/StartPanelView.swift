import SwiftUI

/// Welcome sheet: create or open a project, or jump back into a recent one.
/// Shown on first launch and from File > New Project.
struct StartPanelView: View {
    @EnvironmentObject private var store: WorkspaceStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HStack(spacing: 0) {
            actionsColumn
            Divider()
            recentsColumn
        }
        .frame(width: 720, height: 440)
    }

    // MARK: - Actions

    private var actionsColumn: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "play.rectangle.on.rectangle.fill")
                    .font(.system(size: 25, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(
                        LinearGradient(
                            colors: [PandaColor.amber, PandaColor.amber.opacity(0.72)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: RoundedRectangle(cornerRadius: 12)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text("PandaSlides")
                        .font(.title2.weight(.bold))
                    Text("Presentation operator for macOS")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, 24)

            startButton(
                "New Blank Project",
                subtitle: "Start from an empty rundown",
                icon: "doc",
                action: .newBlank
            )
            startButton(
                "New Sunday Service",
                subtitle: "Welcome, worship, scripture, message, closing",
                icon: "calendar",
                action: .newSundayService
            )
            startButton(
                "Open Demo Service",
                subtitle: "Explore a fully built example",
                icon: "play.square.stack",
                action: .openDemo
            )
            startButton(
                "Open Project\u{2026}",
                subtitle: "Browse for a .pandaslides file",
                icon: "folder",
                action: .openPanel
            )

            Spacer()
        }
        .padding(24)
        .frame(width: 330)
        .background(.background.secondary)
    }

    private func startButton(_ title: String, subtitle: String, icon: String, action: ProjectAction) -> some View {
        Button {
            dismiss()
            store.request(action)
        } label: {
            HStack(spacing: 11) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 22)

                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 13, weight: .medium))
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(HoverHighlightButtonStyle())
    }

    // MARK: - Recents

    private var recentsColumn: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recent Projects")
                .font(.headline)
                .padding(.top, 24)
                .padding(.horizontal, 24)

            if store.recentProjects.isEmpty {
                Spacer()
                ContentUnavailableView {
                    Label("No Recent Projects", systemImage: "clock")
                } description: {
                    Text("Projects you open or save will show up here.")
                }
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 2) {
                        ForEach(store.recentProjects) { recent in
                            recentRow(recent)
                        }
                    }
                    .padding(.horizontal, 14)
                }
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func recentRow(_ recent: RecentProject) -> some View {
        Button {
            dismiss()
            store.request(.open(recent.url))
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "doc.richtext")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.accentColor)

                VStack(alignment: .leading, spacing: 1) {
                    Text(recent.name)
                        .font(.system(size: 13, weight: .medium))
                        .lineLimit(1)
                    Text(recent.url.deletingLastPathComponent().path(percentEncoded: false))
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.head)
                }

                Spacer(minLength: 8)

                Text(recent.lastOpened, format: .relative(presentation: .named))
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 7)
            .padding(.horizontal, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(HoverHighlightButtonStyle())
        .contextMenu {
            Button("Show in Finder") {
                NSWorkspace.shared.activateFileViewerSelecting([recent.url])
            }
            Button("Remove from Recents") {
                store.removeRecentProject(recent)
            }
        }
    }
}

/// Plain button that highlights subtly on hover, like sidebar rows.
struct HoverHighlightButtonStyle: ButtonStyle {
    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                Color.primary.opacity(configuration.isPressed ? 0.12 : isHovered ? 0.06 : 0),
                in: RoundedRectangle(cornerRadius: 7)
            )
            .onHover { hovering in
                isHovered = hovering
            }
    }
}
