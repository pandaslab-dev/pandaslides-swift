import SwiftUI

struct StageOutputView: View {
    @EnvironmentObject private var store: WorkspaceStore
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let theme = PandaTheme.current(for: colorScheme)

        TimelineView(.periodic(from: Date(), by: 1)) { timeline in
            VStack(spacing: 0) {
                stageHeader(date: timeline.date, theme: theme)

                HStack(spacing: 0) {
                    currentPanel(theme: theme)
                    nextPanel(theme: theme)
                }
            }
            .background(theme.appBackground)
        }
    }

    private func stageHeader(date: Date, theme: PandaTheme) -> some View {
        HStack(spacing: 12) {
            outputModeBadge(theme: theme)

            Text(currentSectionTitle)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(theme.primaryText)
                .lineLimit(1)

            Spacer()

            Text(slideCountText)
                .font(.system(size: 20, weight: .medium, design: .monospaced))
                .foregroundStyle(theme.secondaryText)

            Text(date, format: .dateTime.hour().minute().second())
                .font(.system(size: 34, weight: .bold, design: .monospaced))
                .foregroundStyle(theme.primaryText)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(theme.panelHeaderBackground)
        .overlay(alignment: .bottom) {
            Rectangle().fill(theme.separator).frame(height: 1)
        }
    }

    private func currentPanel(theme: PandaTheme) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("CURRENT")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(theme.live)

            SlideRendererView(slide: store.outputMode == .live ? store.liveSlide : nil)
                .frame(minHeight: 230)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay {
                    RoundedRectangle(cornerRadius: 8).stroke(theme.border, lineWidth: 1)
                }

            Text(currentStageText)
                .font(.system(size: 44, weight: .bold))
                .foregroundStyle(theme.primaryText)
                .lineSpacing(7)
                .minimumScaleFactor(0.52)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.panelBackground)
    }

    private func nextPanel(theme: PandaTheme) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("NEXT")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(theme.accent)
                Spacer()
                Text(store.queuedSlide?.title ?? "")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(theme.secondaryText)
                    .lineLimit(1)
            }

            SlideRendererView(slide: store.nextSlide)
                .frame(height: 185)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay {
                    RoundedRectangle(cornerRadius: 8).stroke(theme.border, lineWidth: 1)
                }

            Text(nextStageText)
                .font(.system(size: 31, weight: .semibold))
                .foregroundStyle(theme.secondaryText)
                .lineSpacing(5)
                .minimumScaleFactor(0.55)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(18)
        .frame(width: 390)
        .frame(maxHeight: .infinity)
        .background(theme.panelSecondaryBackground)
        .overlay(alignment: .leading) {
            Rectangle().fill(theme.separator).frame(width: 1)
        }
    }

    private func outputModeBadge(theme: PandaTheme) -> some View {
        let color: Color = switch store.outputMode {
        case .live: theme.live
        case .blackout: theme.blackout
        case .logo: theme.accent
        }

        return Text(store.outputMode.title.uppercased())
            .font(.system(size: 13, weight: .heavy))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(color)
            .clipShape(RoundedRectangle(cornerRadius: 5))
    }

    private var currentStageText: String {
        switch store.outputMode {
        case .live:
            return store.liveSlide?.body.isEmpty == false ? store.liveSlide?.body ?? "" : store.liveSlide?.title ?? "No live slide"
        case .blackout:
            return "BLACKOUT"
        case .logo:
            return "LOGO / HOLDING"
        }
    }

    private var nextStageText: String {
        store.nextSlide?.body.isEmpty == false ? store.nextSlide?.body ?? "" : store.nextSlide?.title ?? "No next slide"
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
            return "0 / \(store.flattenedSlides.count)"
        }
        return "\(index + 1) / \(store.flattenedSlides.count)"
    }
}
