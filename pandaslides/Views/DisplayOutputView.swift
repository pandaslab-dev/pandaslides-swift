import SwiftUI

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

struct HoldingScreenView: View {
    var body: some View {
        ZStack {
            Color.black
            VStack(spacing: 18) {
                Text("PandaSlides")
                    .font(.system(size: 68, weight: .bold))
                    .foregroundStyle(Color(hex: "#f0b84a"))
                Rectangle()
                    .fill(Color(hex: "#f0b84a"))
                    .frame(width: 360, height: 6)
                Text(" ")
                    .font(.system(size: 24))
            }
        }
    }
}
