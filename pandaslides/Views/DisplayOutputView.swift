import SwiftUI

/// Audience-facing output: the live slide, black, or the logo screen.
struct DisplayOutputView: View {
    @EnvironmentObject private var store: WorkspaceStore

    var body: some View {
        ZStack {
            switch store.outputMode {
            case .live:
                SlideRendererView(slide: store.liveSlide)
            case .blackout:
                Color.black
            case .logo:
                HoldingScreenView()
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
    }
}

/// Logo / holding screen shown between service moments.
struct HoldingScreenView: View {
    var body: some View {
        GeometryReader { proxy in
            let scale = min(proxy.size.width / 1920, proxy.size.height / 1080)

            ZStack {
                RadialGradient(
                    colors: [Color(hex: "#141a26"), Color(hex: "#05070b")],
                    center: .center,
                    startRadius: 0,
                    endRadius: max(proxy.size.width, proxy.size.height) * 0.7
                )

                VStack(spacing: 30 * scale) {
                    Image(systemName: "play.rectangle.on.rectangle.fill")
                        .font(.system(size: 110 * scale, weight: .medium))
                        .foregroundStyle(PandaColor.amber)

                    Text("PandaSlides")
                        .font(.system(size: 72 * scale, weight: .bold))
                        .foregroundStyle(Color(hex: "#f4f1ea"))

                    Capsule()
                        .fill(PandaColor.amber.opacity(0.85))
                        .frame(width: 320 * scale, height: 6 * scale)
                }
            }
        }
        .ignoresSafeArea()
    }
}
