import SwiftUI

/// Bottom operator bar: queued/live previews, live transport, and output
/// state controls. Bare keys (Space, arrows, B, L) are handled by
/// TransportKeyMonitor so they never fire while typing.
struct TransportView: View {
    @EnvironmentObject private var store: WorkspaceStore
    @EnvironmentObject private var windows: WindowCoordinator

    var body: some View {
        HStack(spacing: 16) {
            preview(title: "Queued", slide: store.queuedSlide, accent: PandaColor.queued)
            preview(title: "Live", slide: activeLiveSlide, accent: PandaColor.live)

            Divider()
                .padding(.vertical, 10)

            transportCluster

            Divider()
                .padding(.vertical, 10)

            outputCluster

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(height: 116)
        .background(.bar)
        .overlay(alignment: .top) {
            Divider()
        }
    }

    /// What the audience sees right now, mirroring blackout/logo states.
    private var activeLiveSlide: Slide? {
        store.outputMode == .live ? store.liveSlide : nil
    }

    private var transportCluster: some View {
        VStack(spacing: 7) {
            HStack(spacing: 8) {
                Button {
                    store.previousLive()
                } label: {
                    Image(systemName: "backward.frame.fill")
                        .frame(width: 26, height: 20)
                }
                .help("Previous live slide (\u{2190})")

                Button {
                    store.goLive()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill")
                        Text("Go Live")
                            .fontWeight(.bold)
                        KeyCap("space")
                    }
                    .frame(width: 136, height: 20)
                }
                .buttonStyle(.borderedProminent)
                .help("Send the queued slide to the output (Space or Return)")

                Button {
                    store.nextLive()
                } label: {
                    Image(systemName: "forward.frame.fill")
                        .frame(width: 26, height: 20)
                }
                .help("Next live slide (\u{2192})")
            }
            .controlSize(.large)

            HStack(spacing: 8) {
                Button {
                    store.queuePrevious()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.up")
                        Text("Queue")
                    }
                    .frame(width: 82)
                }
                .help("Queue the previous slide (\u{2191})")

                Button {
                    store.queueNext()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.down")
                        Text("Queue")
                    }
                    .frame(width: 82)
                }
                .help("Queue the next slide (\u{2193})")
            }
            .controlSize(.small)
        }
        .buttonStyle(.bordered)
    }

    private var outputCluster: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                Toggle(isOn: outputModeBinding(.blackout)) {
                    HStack(spacing: 6) {
                        Image(systemName: "moon.fill")
                        Text("Blackout")
                        KeyCap("B")
                    }
                    .frame(width: 108)
                }
                .tint(PandaColor.blackout)
                .help("Black out the display (B)")

                Toggle(isOn: outputModeBinding(.logo)) {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkles")
                        Text("Logo")
                        KeyCap("L")
                    }
                    .frame(width: 108)
                }
                .tint(PandaColor.amber)
                .help("Show the logo screen (L)")
            }

            HStack(spacing: 8) {
                Toggle(isOn: displayWindowBinding) {
                    HStack(spacing: 6) {
                        Image(systemName: "tv")
                        Text("Display")
                    }
                    .frame(width: 108)
                }
                .help(windows.isDisplayWindowOpen ? "Close the display window" : "Open the display window")

                Toggle(isOn: stageWindowBinding) {
                    HStack(spacing: 6) {
                        Image(systemName: "person.crop.rectangle")
                        Text("Monitor")
                    }
                    .frame(width: 108)
                }
                .help(windows.isStageWindowOpen ? "Close the stage monitor" : "Open the stage monitor")
            }
        }
        .toggleStyle(.button)
        .buttonStyle(.bordered)
        .controlSize(.small)
    }

    private func outputModeBinding(_ mode: OutputMode) -> Binding<Bool> {
        Binding(
            get: { store.outputMode == mode },
            set: { isOn in
                store.outputMode = isOn ? mode : .live
            }
        )
    }

    private var displayWindowBinding: Binding<Bool> {
        Binding(
            get: { windows.isDisplayWindowOpen },
            set: { _ in windows.toggleDisplayWindow(store: store) }
        )
    }

    private var stageWindowBinding: Binding<Bool> {
        Binding(
            get: { windows.isStageWindowOpen },
            set: { _ in windows.toggleStageWindow(store: store) }
        )
    }

    private func preview(title: String, slide: Slide?, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Circle()
                    .fill(accent)
                    .frame(width: 6, height: 6)
                Text(title.uppercased())
                    .font(.system(size: 9.5, weight: .bold))
                    .kerning(0.7)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                Text(previewSubtitle(slide: slide, title: title))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }

            SlideRendererView(slide: slide)
                .frame(width: 150, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay {
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(accent.opacity(slide == nil ? 0.25 : 0.65), lineWidth: 1.5)
                }
        }
        .frame(width: 150)
    }

    private func previewSubtitle(slide: Slide?, title: String) -> String {
        if let slide {
            return slide.title
        }
        return title == "Live" ? store.outputMode.title : "None"
    }
}

/// A small keyboard-key hint, e.g. inside the Go Live button.
struct KeyCap: View {
    var label: String

    init(_ label: String) {
        self.label = label
    }

    var body: some View {
        Text(label)
            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
            .padding(.horizontal, 4)
            .padding(.vertical, 1.5)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 3))
            .opacity(0.85)
    }
}
