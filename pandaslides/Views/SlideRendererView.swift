import AppKit
import SwiftUI

struct SlideRendererView: View {
    var slide: Slide?
    var showSafeArea = false
    var selectedElementID: String?

    var body: some View {
        GeometryReader { proxy in
            let canvasSize = slide?.design.canvasSize ?? .widescreen
            let rect = fittedRect(container: proxy.size, aspectRatio: canvasSize.width / canvasSize.height)

            ZStack {
                if let slide {
                    SlideDesignRenderView(
                        slide: slide,
                        scale: rect.width / canvasSize.width,
                        showSafeArea: showSafeArea,
                        selectedElementID: selectedElementID
                    )
                } else {
                    Color.black
                }
            }
            .frame(width: rect.width, height: rect.height)
            .clipShape(Rectangle())
            .position(x: rect.midX, y: rect.midY)
        }
        .background(Color.black)
    }

    private func fittedRect(container: CGSize, aspectRatio: Double) -> CGRect {
        guard container.width > 0, container.height > 0 else {
            return .zero
        }

        let containerRatio = container.width / container.height
        let width: Double
        let height: Double

        if containerRatio > aspectRatio {
            height = container.height
            width = height * aspectRatio
        } else {
            width = container.width
            height = width / aspectRatio
        }

        return CGRect(
            x: (container.width - width) / 2,
            y: (container.height - height) / 2,
            width: width,
            height: height
        )
    }
}

struct SlideDesignRenderView: View {
    var slide: Slide
    var scale: Double
    var showSafeArea: Bool
    var selectedElementID: String?

    var body: some View {
        let canvas = slide.design.canvasSize

        ZStack(alignment: .topLeading) {
            SlideBackgroundRenderView(background: slide.design.background, scale: scale)

            ForEach(slide.design.elements.filter(\.visible).sorted(by: { $0.zIndex < $1.zIndex })) { element in
                SlideElementRenderView(element: element, scale: scale)
                    .frame(width: element.frame.width * scale, height: element.frame.height * scale)
                    .position(x: element.frame.midX * scale, y: element.frame.midY * scale)
                    .rotationEffect(.degrees(element.rotation))
                    .opacity(element.opacity)
                    .overlay {
                        if selectedElementID == element.id {
                            Rectangle()
                                .stroke(Color(hex: "#e0a134"), style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
                        }
                    }
            }

            if showSafeArea && slide.design.safeAreaEnabled {
                Rectangle()
                    .stroke(Color.white.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [8, 8]))
                    .frame(width: (canvas.width - 180) * scale, height: (canvas.height - 150) * scale)
                    .position(x: canvas.width * scale / 2, y: canvas.height * scale / 2)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: canvas.width * scale, height: canvas.height * scale)
    }
}

struct SlideBackgroundRenderView: View {
    var background: SlideBackground
    var scale: Double

    var body: some View {
        ZStack {
            switch background.kind {
            case .solid:
                background.solidColor.swiftUIColor
            case .gradient:
                gradientView
            case .image:
                if let media = background.image,
                   let image = PandaImageLoader.image(from: media) {
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFill()
                        .blur(radius: background.blurAmount * scale)
                } else {
                    gradientView
                }
            case .video:
                background.solidColor.swiftUIColor
                Text("Video Background")
                    .font(.system(size: 28 * scale, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.38))
            }

            if background.dimAmount > 0 {
                Color.black.opacity(background.dimAmount)
            }
        }
    }

    @ViewBuilder
    private var gradientView: some View {
        if let gradient = background.gradient {
            switch gradient.direction {
            case .vertical:
                LinearGradient(colors: [gradient.startColor.swiftUIColor, gradient.endColor.swiftUIColor], startPoint: .top, endPoint: .bottom)
            case .horizontal:
                LinearGradient(colors: [gradient.startColor.swiftUIColor, gradient.endColor.swiftUIColor], startPoint: .leading, endPoint: .trailing)
            case .diagonal:
                LinearGradient(colors: [gradient.startColor.swiftUIColor, gradient.endColor.swiftUIColor], startPoint: .topLeading, endPoint: .bottomTrailing)
            case .radialHint:
                RadialGradient(colors: [gradient.endColor.swiftUIColor, gradient.startColor.swiftUIColor], center: .center, startRadius: 0, endRadius: 760 * scale)
            }
        } else {
            background.solidColor.swiftUIColor
        }
    }
}

struct SlideElementRenderView: View {
    var element: SlideElement
    var scale: Double

    var body: some View {
        switch element.kind {
        case .text, .scriptureText, .songLyricText:
            if let text = element.text {
                TextElementRenderView(text: text, scale: scale)
            }
        case .image:
            ImageElementRenderView(media: element.image)
        case .shape:
            ShapeElementRenderView(shape: element.shape)
        case .lowerThird:
            LowerThirdElementRenderView(lowerThird: element.lowerThird, scale: scale)
        }
    }
}

struct TextElementRenderView: View {
    var text: TextElementProperties
    var scale: Double

    var body: some View {
        ZStack {
            if let fill = text.backgroundFill {
                RoundedRectangle(cornerRadius: 10 * scale)
                    .fill(fill.swiftUIColor)
            }

            Text(text.displayText)
                .font(.custom(text.fontFamily, size: text.fontSize * scale).weight(text.weight.swiftUI))
                .kerning(text.characterSpacing * scale)
                .lineSpacing(max(0, (text.lineHeight - 1) * text.fontSize * scale))
                .multilineTextAlignment(text.alignment.swiftUI)
                .foregroundStyle(text.textColor.swiftUIColor)
                .shadow(
                    color: (text.shadow?.color.swiftUIColor ?? .clear),
                    radius: (text.shadow?.radius ?? 0) * scale,
                    x: (text.shadow?.x ?? 0) * scale,
                    y: (text.shadow?.y ?? 0) * scale
                )
                .shadow(
                    color: (text.outline?.color.swiftUIColor ?? .clear),
                    radius: 0,
                    x: (text.outline?.width ?? 0) * scale,
                    y: 0
                )
                .padding(text.padding * scale)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: text.alignment.frameAlignment)
                .minimumScaleFactor(0.45)
        }
        .clipped()
    }
}

struct ImageElementRenderView: View {
    var media: SlideMedia?

    var body: some View {
        if let media,
           let image = PandaImageLoader.image(from: media) {
            Image(nsImage: image)
                .resizable()
                .scaledToFill()
                .clipped()
        } else {
            ZStack {
                Rectangle().fill(Color.black.opacity(0.32))
                Rectangle().stroke(Color.white.opacity(0.35), style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
                Text("Image")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.62))
            }
        }
    }
}

struct ShapeElementRenderView: View {
    var shape: ShapeProperties?

    var body: some View {
        if let shape {
            switch shape.kind {
            case .rectangle:
                RoundedRectangle(cornerRadius: shape.cornerRadius)
                    .fill(shape.fill.swiftUIColor)
                    .overlay {
                        if let stroke = shape.stroke, shape.strokeWidth > 0 {
                            RoundedRectangle(cornerRadius: shape.cornerRadius)
                                .stroke(stroke.swiftUIColor, lineWidth: shape.strokeWidth)
                        }
                    }
            case .capsule:
                Capsule()
                    .fill(shape.fill.swiftUIColor)
                    .overlay {
                        if let stroke = shape.stroke, shape.strokeWidth > 0 {
                            Capsule().stroke(stroke.swiftUIColor, lineWidth: shape.strokeWidth)
                        }
                    }
            case .line:
                Rectangle()
                    .fill(shape.fill.swiftUIColor)
            }
        }
    }
}

struct LowerThirdElementRenderView: View {
    var lowerThird: LowerThirdProperties?
    var scale: Double

    var body: some View {
        if let lowerThird {
            HStack(spacing: 18 * scale) {
                Rectangle()
                    .fill(lowerThird.accent.swiftUIColor)
                    .frame(width: 8 * scale)
                VStack(alignment: .leading, spacing: 6 * scale) {
                    Text(lowerThird.title)
                        .font(.system(size: 42 * scale, weight: .bold))
                    Text(lowerThird.subtitle)
                        .font(.system(size: 26 * scale, weight: .medium))
                        .opacity(0.78)
                }
                .foregroundStyle(.white)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 28 * scale)
            .background(lowerThird.fill.swiftUIColor)
        }
    }
}

enum PandaImageLoader {
    static func image(from media: SlideMedia) -> NSImage? {
        if media.dataUrl.hasPrefix("data:") {
            guard let commaIndex = media.dataUrl.firstIndex(of: ",") else {
                return nil
            }
            let base64 = String(media.dataUrl[media.dataUrl.index(after: commaIndex)...])
            guard let data = Data(base64Encoded: base64) else {
                return nil
            }
            return NSImage(data: data)
        }

        if let url = URL(string: media.dataUrl), url.isFileURL {
            return NSImage(contentsOf: url)
        }

        return NSImage(contentsOfFile: media.dataUrl)
    }
}

extension TextAlignmentValue {
    var frameAlignment: Alignment {
        switch self {
        case .left: .leading
        case .center: .center
        case .right: .trailing
        }
    }
}
