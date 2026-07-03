import SwiftUI

struct TransportView: View {
    @EnvironmentObject private var store: WorkspaceStore
    @EnvironmentObject private var windows: WindowCoordinator
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("appAppearance") private var appAppearanceRaw = AppAppearance.system.rawValue

    var body: some View {
        let theme = PandaTheme.current(for: colorScheme)
        let appearance = AppAppearance(rawValue: appAppearanceRaw) ?? .system

        HStack(spacing: 12) {
            preview(title: "Queued", slide: store.queuedSlide, accent: theme.accent, theme: theme)
            preview(title: "Live", slide: store.liveSlide, accent: theme.live, theme: theme)

            Divider()
                .overlay(theme.separator)

            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    Button {
                        store.previousLive()
                    } label: {
                        Label("Previous", systemImage: "backward.end.fill")
                    }

                    Button {
                        store.goLive()
                    } label: {
                        Label("Go Live", systemImage: "play.fill")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .keyboardShortcut(.space, modifiers: [])
                    .tint(theme.accent)

                    Button {
                        store.nextLive()
                    } label: {
                        Label("Next", systemImage: "forward.end.fill")
                    }
                }

                HStack(spacing: 8) {
                    Button {
                        store.queuePrevious()
                    } label: {
                        Label("Queue Prev", systemImage: "arrow.up")
                    }

                    Button {
                        store.queueNext()
                    } label: {
                        Label("Queue Next", systemImage: "arrow.down")
                    }
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    Button {
                        store.toggleBlackout()
                    } label: {
                        Label("Blackout", systemImage: "circle.fill")
                    }
                    .tint(store.outputMode == .blackout ? theme.blackout : theme.controlBackground)

                    Button {
                        store.toggleLogo()
                    } label: {
                        Label("Logo", systemImage: "sparkles")
                    }
                    .tint(store.outputMode == .logo ? theme.accent : theme.controlBackground)
                }

                HStack(spacing: 8) {
                    Button {
                        windows.toggleDisplayWindow(store: store, appearance: appearance)
                    } label: {
                        Label("Display", systemImage: "tv")
                    }
                    .tint(windows.isDisplayWindowOpen ? theme.live : theme.controlBackground)

                    Button {
                        windows.toggleStageWindow(store: store, appearance: appearance)
                    } label: {
                        Label("Monitor", systemImage: "rectangle.inset.filled.and.person.filled")
                    }
                    .tint(windows.isStageWindowOpen ? theme.live : theme.controlBackground)
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(10)
        .background(theme.panelHeaderBackground)
        .overlay(alignment: .top) {
            Rectangle().fill(theme.separator).frame(height: 1)
        }
    }

    private func preview(title: String, slide: Slide?, accent: Color, theme: PandaTheme) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(accent)
                Spacer()
                Text(slide?.title ?? "None")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(theme.secondaryText)
                    .lineLimit(1)
            }

            SlideRendererView(slide: slide)
                .frame(width: 178, height: 100)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay {
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(accent.opacity(0.8), lineWidth: 1)
                }
        }
        .frame(width: 190)
    }
}
