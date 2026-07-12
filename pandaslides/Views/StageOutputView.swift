import SwiftUI

/// Stage monitor for people on platform: current output, what's next,
/// section context, slide count, and a large clock.
struct StageOutputView: View {
    @EnvironmentObject private var store: WorkspaceStore

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            VStack(spacing: 0) {
                header(date: timeline.date)
                Divider()

                HStack(spacing: 0) {
                    currentPanel
                    Divider()
                    nextPanel
                }
            }
            .background(Color(nsColor: .windowBackgroundColor))
        }
    }

    private func header(date: Date) -> some View {
        HStack(spacing: 14) {
            OutputModeBadge(mode: store.outputMode)
                .scaleEffect(1.25, anchor: .leading)

            Text(currentSectionTitle)
                .font(.system(size: 22, weight: .semibold))
                .lineLimit(1)

            Spacer()

            Text(slideCountText)
                .font(.system(size: 20, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary)

            Text(date, format: .dateTime.hour().minute().second())
                .font(.system(size: 34, weight: .bold, design: .monospaced))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.bar)
    }

    private var currentPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Current", systemImage: "dot.radiowaves.left.and.right")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(PandaColor.live)
                .labelStyle(.titleAndIcon)

            SlideRendererView(slide: store.outputMode == .live ? store.liveSlide : nil)
                .aspectRatio(16 / 9, contentMode: .fit)
                .frame(maxHeight: 300)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay {
                    RoundedRectangle(cornerRadius: 8).strokeBorder(.separator)
                }

            Text(currentStageText)
                .font(.system(size: 42, weight: .bold))
                .lineSpacing(6)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var nextPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Next", systemImage: "arrow.turn.down.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(PandaColor.queued)

                Spacer()

                Text(store.nextSlide?.title ?? "")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            SlideRendererView(slide: store.nextSlide)
                .aspectRatio(16 / 9, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay {
                    RoundedRectangle(cornerRadius: 8).strokeBorder(.separator)
                }

            Text(nextStageText)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.secondary)
                .lineSpacing(4)
                .minimumScaleFactor(0.55)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(20)
        .frame(width: 380)
        .frame(maxHeight: .infinity)
        .background(Color(nsColor: .underPageBackgroundColor))
    }

    private var currentStageText: String {
        switch store.outputMode {
        case .live:
            guard let liveSlide = store.liveSlide else {
                return "No live slide"
            }
            return liveSlide.body.isEmpty ? liveSlide.title : liveSlide.body
        case .blackout:
            return "BLACKOUT"
        case .logo:
            return "LOGO / HOLDING"
        }
    }

    private var nextStageText: String {
        guard let nextSlide = store.nextSlide else {
            return "End of rundown"
        }
        return nextSlide.body.isEmpty ? nextSlide.title : nextSlide.body
    }

    private var currentSectionTitle: String {
        guard let liveSlideID = store.liveSlideID,
              let flattened = store.flattenedSlides.first(where: { $0.slide.id == liveSlideID }) else {
            return "No Section"
        }
        return flattened.serviceItemTitle
    }

    private var slideCountText: String {
        guard let liveSlideID = store.liveSlideID,
              let index = store.flattenedSlides.firstIndex(where: { $0.slide.id == liveSlideID }) else {
            return "\u{2013} / \(store.flattenedSlides.count)"
        }
        return "\(index + 1) / \(store.flattenedSlides.count)"
    }
}
