import SwiftUI

struct StartPanelView: View {
    @EnvironmentObject private var store: WorkspaceStore
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let theme = PandaTheme.current(for: colorScheme)

        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                Text("PandaSlides")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(theme.primaryText)

                Text("Projects")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(theme.mutedText)
                    .textCase(.uppercase)

                startButton("New Blank Project", icon: "doc.badge.plus", theme: theme) {
                    store.newBlankProject()
                    dismiss()
                }

                startButton("New Sunday Service", icon: "calendar.badge.plus", theme: theme) {
                    store.newSundayServiceProject()
                    dismiss()
                }

                startButton("Open Demo Service", icon: "play.square.stack", theme: theme) {
                    store.loadDemoProject()
                    dismiss()
                }

                startButton("Open File...", icon: "folder", theme: theme) {
                    store.openProjectWithPanel()
                    dismiss()
                }

                Spacer()
            }
            .frame(width: 270)
            .padding(18)
            .background(theme.panelSecondaryBackground)

            VStack(alignment: .leading, spacing: 12) {
                Text("Recent")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(theme.primaryText)

                if store.recentProjects.isEmpty {
                    Text("No recent projects yet.")
                        .font(.system(size: 12))
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(store.recentProjects) { recent in
                        Button {
                            store.openProject(from: recent.url)
                            dismiss()
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(recent.name)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(theme.primaryText)
                                Text(recent.path)
                                    .font(.system(size: 11))
                                    .foregroundStyle(theme.mutedText)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 8)
                            .padding(.horizontal, 10)
                            .background(theme.controlBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer()
            }
            .padding(18)
            .frame(width: 430)
            .background(theme.panelBackground)
        }
        .frame(width: 700, height: 430)
    }

    private func startButton(_ title: String, icon: String, theme: PandaTheme, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: icon)
                    .frame(width: 18)
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                Spacer()
            }
            .foregroundStyle(theme.primaryText)
            .padding(.vertical, 9)
            .padding(.horizontal, 10)
            .background(theme.controlBackground)
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
    }
}
