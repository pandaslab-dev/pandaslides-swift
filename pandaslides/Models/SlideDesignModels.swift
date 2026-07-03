import AppKit
import Foundation
import SwiftUI

struct CanvasSize: Codable, Equatable {
    var width: Double
    var height: Double

    static let widescreen = CanvasSize(width: 1920, height: 1080)
}

struct CanvasFrame: Codable, Equatable {
    var x: Double
    var y: Double
    var width: Double
    var height: Double

    var midX: Double { x + width / 2 }
    var midY: Double { y + height / 2 }

    func offsetBy(dx: Double, dy: Double) -> CanvasFrame {
        CanvasFrame(x: x + dx, y: y + dy, width: width, height: height)
    }

    func resizedBy(dw: Double, dh: Double) -> CanvasFrame {
        CanvasFrame(
            x: x,
            y: y,
            width: max(80, width + dw),
            height: max(48, height + dh)
        )
    }
}

struct RGBAColor: Codable, Equatable, Hashable {
    var red: Double
    var green: Double
    var blue: Double
    var alpha: Double

    init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    init(hex: String, alpha: Double = 1) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)

        switch cleaned.count {
        case 3:
            red = Double((value >> 8) * 17) / 255
            green = Double(((value >> 4) & 0xF) * 17) / 255
            blue = Double((value & 0xF) * 17) / 255
        case 6:
            red = Double(value >> 16) / 255
            green = Double((value >> 8) & 0xFF) / 255
            blue = Double(value & 0xFF) / 255
        default:
            red = 0
            green = 0
            blue = 0
        }

        self.alpha = alpha
    }

    init(color: Color) {
        let nsColor = NSColor(color).usingColorSpace(.sRGB) ?? .white
        red = Double(nsColor.redComponent)
        green = Double(nsColor.greenComponent)
        blue = Double(nsColor.blueComponent)
        alpha = Double(nsColor.alphaComponent)
    }

    var swiftUIColor: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }

    var nsColor: NSColor {
        NSColor(
            calibratedRed: CGFloat(red),
            green: CGFloat(green),
            blue: CGFloat(blue),
            alpha: CGFloat(alpha)
        )
    }

    static let white = RGBAColor(hex: "#ffffff")
    static let nearWhite = RGBAColor(hex: "#f4f1ea")
    static let black = RGBAColor(hex: "#000000")
    static let amber = RGBAColor(hex: "#e0a134")
    static let warmAmber = RGBAColor(hex: "#c9872a")
    static let darkCanvas = RGBAColor(hex: "#090b10")
    static let deeperCanvas = RGBAColor(hex: "#05070b")
    static let charcoal = RGBAColor(hex: "#161b22")
    static let transparent = RGBAColor(red: 0, green: 0, blue: 0, alpha: 0)
}

enum SlideBackgroundKind: String, Codable, CaseIterable, Identifiable {
    case solid
    case gradient
    case image
    case video

    var id: String { rawValue }
}

enum GradientDirection: String, Codable, CaseIterable, Identifiable {
    case vertical
    case horizontal
    case diagonal
    case radialHint

    var id: String { rawValue }

    var title: String {
        switch self {
        case .vertical: "Vertical"
        case .horizontal: "Horizontal"
        case .diagonal: "Diagonal"
        case .radialHint: "Soft Center"
        }
    }
}

struct GradientBackground: Codable, Equatable {
    var startColor: RGBAColor
    var endColor: RGBAColor
    var direction: GradientDirection
}

struct VideoBackground: Codable, Equatable {
    var name: String
    var dataUrl: String?
}

struct SlideBackground: Codable, Equatable {
    var kind: SlideBackgroundKind
    var solidColor: RGBAColor
    var gradient: GradientBackground?
    var image: SlideMedia?
    var video: VideoBackground?
    var blurAmount: Double
    var dimAmount: Double

    static let defaultDark = SlideBackground(
        kind: .gradient,
        solidColor: .darkCanvas,
        gradient: GradientBackground(
            startColor: RGBAColor(hex: "#05070b"),
            endColor: RGBAColor(hex: "#172033"),
            direction: .diagonal
        ),
        image: nil,
        video: nil,
        blurAmount: 0,
        dimAmount: 0.18
    )

    static let minimalDark = SlideBackground(
        kind: .solid,
        solidColor: .deeperCanvas,
        gradient: nil,
        image: nil,
        video: nil,
        blurAmount: 0,
        dimAmount: 0
    )
}

enum SlideElementKind: String, Codable, CaseIterable, Identifiable {
    case text
    case scriptureText
    case songLyricText
    case image
    case shape
    case lowerThird

    var id: String { rawValue }

    var title: String {
        switch self {
        case .text: "Text"
        case .scriptureText: "Scripture"
        case .songLyricText: "Lyric"
        case .image: "Image"
        case .shape: "Shape"
        case .lowerThird: "Lower Third"
        }
    }
}

enum TextFontWeight: String, Codable, CaseIterable, Identifiable {
    case regular
    case medium
    case semibold
    case bold
    case heavy

    var id: String { rawValue }

    var title: String {
        switch self {
        case .regular: "Regular"
        case .medium: "Medium"
        case .semibold: "Semibold"
        case .bold: "Bold"
        case .heavy: "Heavy"
        }
    }

    var swiftUI: Font.Weight {
        switch self {
        case .regular: .regular
        case .medium: .medium
        case .semibold: .semibold
        case .bold: .bold
        case .heavy: .heavy
        }
    }
}

enum TextAlignmentValue: String, Codable, CaseIterable, Identifiable {
    case left
    case center
    case right

    var id: String { rawValue }

    var swiftUI: TextAlignment {
        switch self {
        case .left: .leading
        case .center: .center
        case .right: .trailing
        }
    }
}

struct TextShadow: Codable, Equatable {
    var color: RGBAColor
    var radius: Double
    var x: Double
    var y: Double

    static let soft = TextShadow(
        color: RGBAColor(red: 0, green: 0, blue: 0, alpha: 0.55),
        radius: 18,
        x: 0,
        y: 8
    )
}

struct TextOutline: Codable, Equatable {
    var color: RGBAColor
    var width: Double
}

struct TextElementProperties: Codable, Equatable {
    var text: String
    var fontFamily: String
    var fontSize: Double
    var weight: TextFontWeight
    var textColor: RGBAColor
    var alignment: TextAlignmentValue
    var lineHeight: Double
    var characterSpacing: Double
    var uppercase: Bool
    var shadow: TextShadow?
    var outline: TextOutline?
    var backgroundFill: RGBAColor?
    var padding: Double

    var displayText: String {
        uppercase ? text.uppercased() : text
    }

    static func lyric(_ text: String) -> TextElementProperties {
        TextElementProperties(
            text: text,
            fontFamily: "Avenir Next",
            fontSize: 78,
            weight: .semibold,
            textColor: .nearWhite,
            alignment: .center,
            lineHeight: 1.12,
            characterSpacing: 0,
            uppercase: false,
            shadow: .soft,
            outline: nil,
            backgroundFill: nil,
            padding: 18
        )
    }

    static func title(_ text: String) -> TextElementProperties {
        TextElementProperties(
            text: text,
            fontFamily: "Avenir Next",
            fontSize: 92,
            weight: .bold,
            textColor: .nearWhite,
            alignment: .center,
            lineHeight: 1.02,
            characterSpacing: 0,
            uppercase: false,
            shadow: .soft,
            outline: nil,
            backgroundFill: nil,
            padding: 18
        )
    }
}

enum ShapeKind: String, Codable, CaseIterable, Identifiable {
    case rectangle
    case capsule
    case line

    var id: String { rawValue }
}

struct ShapeProperties: Codable, Equatable {
    var kind: ShapeKind
    var fill: RGBAColor
    var stroke: RGBAColor?
    var strokeWidth: Double
    var cornerRadius: Double
}

struct LowerThirdProperties: Codable, Equatable {
    var title: String
    var subtitle: String
    var fill: RGBAColor
    var accent: RGBAColor
}

struct SlideElement: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var kind: SlideElementKind
    var frame: CanvasFrame
    var rotation: Double
    var opacity: Double
    var locked: Bool
    var visible: Bool
    var zIndex: Int
    var text: TextElementProperties?
    var image: SlideMedia?
    var shape: ShapeProperties?
    var lowerThird: LowerThirdProperties?

    init(
        id: String = UUID().uuidString,
        name: String,
        kind: SlideElementKind,
        frame: CanvasFrame,
        rotation: Double = 0,
        opacity: Double = 1,
        locked: Bool = false,
        visible: Bool = true,
        zIndex: Int,
        text: TextElementProperties? = nil,
        image: SlideMedia? = nil,
        shape: ShapeProperties? = nil,
        lowerThird: LowerThirdProperties? = nil
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.frame = frame
        self.rotation = rotation
        self.opacity = opacity
        self.locked = locked
        self.visible = visible
        self.zIndex = zIndex
        self.text = text
        self.image = image
        self.shape = shape
        self.lowerThird = lowerThird
    }
}

struct SlideDesign: Codable, Equatable {
    var canvasSize: CanvasSize
    var background: SlideBackground
    var elements: [SlideElement]
    var themeId: String?
    var safeAreaEnabled: Bool

    static func centeredLyric(text: String, themeId: String? = "centerLyric") -> SlideDesign {
        SlideDesign(
            canvasSize: .widescreen,
            background: .defaultDark,
            elements: [
                SlideElement(
                    name: "Lyric",
                    kind: .songLyricText,
                    frame: CanvasFrame(x: 220, y: 340, width: 1480, height: 360),
                    zIndex: 10,
                    text: .lyric(text)
                )
            ],
            themeId: themeId,
            safeAreaEnabled: true
        )
    }
}
