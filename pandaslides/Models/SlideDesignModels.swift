import AppKit
import Foundation
import SwiftUI

// Design models decode leniently: any missing or malformed field falls back to
// a sensible default instead of failing the whole project, so hand-edited and
// older `.pandaslides` files keep their designs.

struct CanvasSize: Codable, Equatable {
    var width: Double
    var height: Double

    static let widescreen = CanvasSize(width: 1920, height: 1080)

    init(width: Double, height: Double) {
        self.width = width
        self.height = height
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        width = container.decoded(.width, default: Self.widescreen.width)
        height = container.decoded(.height, default: Self.widescreen.height)
    }
}

struct CanvasFrame: Codable, Equatable {
    var x: Double
    var y: Double
    var width: Double
    var height: Double

    static let minWidth = 40.0
    static let minHeight = 24.0

    var midX: Double { x + width / 2 }
    var midY: Double { y + height / 2 }

    init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        x = container.decoded(.x, default: 0)
        y = container.decoded(.y, default: 0)
        width = container.decoded(.width, default: 400)
        height = container.decoded(.height, default: 200)
    }

    func offsetBy(dx: Double, dy: Double) -> CanvasFrame {
        CanvasFrame(x: x + dx, y: y + dy, width: width, height: height)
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

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        red = container.decoded(.red, default: 1)
        green = container.decoded(.green, default: 1)
        blue = container.decoded(.blue, default: 1)
        alpha = container.decoded(.alpha, default: 1)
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

    var title: String {
        switch self {
        case .solid: "Solid"
        case .gradient: "Gradient"
        case .image: "Image"
        case .video: "Video"
        }
    }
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

    init(startColor: RGBAColor, endColor: RGBAColor, direction: GradientDirection) {
        self.startColor = startColor
        self.endColor = endColor
        self.direction = direction
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        startColor = container.decoded(.startColor, default: .darkCanvas)
        endColor = container.decoded(.endColor, default: .charcoal)
        direction = container.decoded(.direction, default: .diagonal)
    }
}

struct VideoBackground: Codable, Equatable {
    var name: String
    var dataUrl: String?

    init(name: String, dataUrl: String? = nil) {
        self.name = name
        self.dataUrl = dataUrl
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = container.decoded(.name, default: "Video")
        dataUrl = container.decodedOptional(.dataUrl)
    }
}

struct SlideBackground: Codable, Equatable {
    var kind: SlideBackgroundKind
    var solidColor: RGBAColor
    var gradient: GradientBackground?
    var image: SlideMedia?
    var video: VideoBackground?
    var blurAmount: Double
    var dimAmount: Double

    init(
        kind: SlideBackgroundKind,
        solidColor: RGBAColor,
        gradient: GradientBackground? = nil,
        image: SlideMedia? = nil,
        video: VideoBackground? = nil,
        blurAmount: Double = 0,
        dimAmount: Double = 0
    ) {
        self.kind = kind
        self.solidColor = solidColor
        self.gradient = gradient
        self.image = image
        self.video = video
        self.blurAmount = blurAmount
        self.dimAmount = dimAmount
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        kind = container.decoded(.kind, default: .solid)
        solidColor = container.decoded(.solidColor, default: .darkCanvas)
        gradient = container.decodedOptional(.gradient)
        image = container.decodedOptional(.image)
        video = container.decodedOptional(.video)
        blurAmount = container.decoded(.blurAmount, default: 0)
        dimAmount = container.decoded(.dimAmount, default: 0)
    }

    static let defaultDark = SlideBackground(
        kind: .gradient,
        solidColor: .darkCanvas,
        gradient: GradientBackground(
            startColor: RGBAColor(hex: "#05070b"),
            endColor: RGBAColor(hex: "#172033"),
            direction: .diagonal
        ),
        dimAmount: 0.18
    )

    static let minimalDark = SlideBackground(kind: .solid, solidColor: .deeperCanvas)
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

    var isText: Bool {
        switch self {
        case .text, .scriptureText, .songLyricText: true
        case .image, .shape, .lowerThird: false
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

    var frameAlignment: Alignment {
        switch self {
        case .left: .leading
        case .center: .center
        case .right: .trailing
        }
    }

    var iconName: String {
        switch self {
        case .left: "text.alignleft"
        case .center: "text.aligncenter"
        case .right: "text.alignright"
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

    init(color: RGBAColor, radius: Double, x: Double, y: Double) {
        self.color = color
        self.radius = radius
        self.x = x
        self.y = y
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        color = container.decoded(.color, default: Self.soft.color)
        radius = container.decoded(.radius, default: Self.soft.radius)
        x = container.decoded(.x, default: 0)
        y = container.decoded(.y, default: Self.soft.y)
    }
}

struct TextOutline: Codable, Equatable {
    var color: RGBAColor
    var width: Double

    init(color: RGBAColor, width: Double) {
        self.color = color
        self.width = width
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        color = container.decoded(.color, default: .black)
        width = container.decoded(.width, default: 0)
    }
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

    init(
        text: String,
        fontFamily: String,
        fontSize: Double,
        weight: TextFontWeight,
        textColor: RGBAColor,
        alignment: TextAlignmentValue,
        lineHeight: Double,
        characterSpacing: Double,
        uppercase: Bool,
        shadow: TextShadow?,
        outline: TextOutline?,
        backgroundFill: RGBAColor?,
        padding: Double
    ) {
        self.text = text
        self.fontFamily = fontFamily
        self.fontSize = fontSize
        self.weight = weight
        self.textColor = textColor
        self.alignment = alignment
        self.lineHeight = lineHeight
        self.characterSpacing = characterSpacing
        self.uppercase = uppercase
        self.shadow = shadow
        self.outline = outline
        self.backgroundFill = backgroundFill
        self.padding = padding
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        text = container.decoded(.text, default: "")
        fontFamily = container.decoded(.fontFamily, default: "Avenir Next")
        fontSize = container.decoded(.fontSize, default: 64)
        weight = container.decoded(.weight, default: .semibold)
        textColor = container.decoded(.textColor, default: .nearWhite)
        alignment = container.decoded(.alignment, default: .center)
        lineHeight = container.decoded(.lineHeight, default: 1.12)
        characterSpacing = container.decoded(.characterSpacing, default: 0)
        uppercase = container.decoded(.uppercase, default: false)
        shadow = container.decodedOptional(.shadow)
        outline = container.decodedOptional(.outline)
        backgroundFill = container.decodedOptional(.backgroundFill)
        padding = container.decoded(.padding, default: 18)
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

    var title: String {
        switch self {
        case .rectangle: "Rectangle"
        case .capsule: "Capsule"
        case .line: "Line"
        }
    }
}

struct ShapeProperties: Codable, Equatable {
    var kind: ShapeKind
    var fill: RGBAColor
    var stroke: RGBAColor?
    var strokeWidth: Double
    var cornerRadius: Double

    init(kind: ShapeKind, fill: RGBAColor, stroke: RGBAColor? = nil, strokeWidth: Double = 0, cornerRadius: Double = 0) {
        self.kind = kind
        self.fill = fill
        self.stroke = stroke
        self.strokeWidth = strokeWidth
        self.cornerRadius = cornerRadius
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        kind = container.decoded(.kind, default: .rectangle)
        fill = container.decoded(.fill, default: .black)
        stroke = container.decodedOptional(.stroke)
        strokeWidth = container.decoded(.strokeWidth, default: 0)
        cornerRadius = container.decoded(.cornerRadius, default: 0)
    }
}

struct LowerThirdProperties: Codable, Equatable {
    var title: String
    var subtitle: String
    var fill: RGBAColor
    var accent: RGBAColor

    init(title: String, subtitle: String, fill: RGBAColor, accent: RGBAColor) {
        self.title = title
        self.subtitle = subtitle
        self.fill = fill
        self.accent = accent
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        title = container.decoded(.title, default: "")
        subtitle = container.decoded(.subtitle, default: "")
        fill = container.decoded(.fill, default: RGBAColor(red: 0, green: 0, blue: 0, alpha: 0.72))
        accent = container.decoded(.accent, default: .amber)
    }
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

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let kind = container.decoded(.kind, default: SlideElementKind.text)
        self.kind = kind
        id = container.decoded(.id, default: UUID().uuidString)
        name = container.decoded(.name, default: kind.title)
        frame = container.decoded(.frame, default: CanvasFrame(x: 360, y: 370, width: 1200, height: 240))
        rotation = container.decoded(.rotation, default: 0)
        opacity = container.decoded(.opacity, default: 1)
        locked = container.decoded(.locked, default: false)
        visible = container.decoded(.visible, default: true)
        zIndex = container.decoded(.zIndex, default: 0)
        text = container.decodedOptional(.text)
        image = container.decodedOptional(.image)
        shape = container.decodedOptional(.shape)
        lowerThird = container.decodedOptional(.lowerThird)
    }
}

struct SlideDesign: Codable, Equatable {
    var canvasSize: CanvasSize
    var background: SlideBackground
    var elements: [SlideElement]
    var themeId: String?
    var safeAreaEnabled: Bool

    init(
        canvasSize: CanvasSize,
        background: SlideBackground,
        elements: [SlideElement],
        themeId: String? = nil,
        safeAreaEnabled: Bool = true
    ) {
        self.canvasSize = canvasSize
        self.background = background
        self.elements = elements
        self.themeId = themeId
        self.safeAreaEnabled = safeAreaEnabled
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        canvasSize = container.decoded(.canvasSize, default: .widescreen)
        background = container.decoded(.background, default: .defaultDark)
        elements = container.decoded(.elements, default: [])
        themeId = container.decodedOptional(.themeId)
        safeAreaEnabled = container.decoded(.safeAreaEnabled, default: true)
    }

    /// Elements in paint order, back to front.
    var orderedElements: [SlideElement] {
        elements.sorted { $0.zIndex < $1.zIndex }
    }

    /// The element that carries the slide's main message text.
    var primaryTextElement: SlideElement? {
        let textElements = orderedElements.filter { $0.text != nil && $0.visible }
        return textElements.first { $0.kind == .songLyricText }
            ?? textElements.first { $0.kind == .scriptureText }
            ?? textElements.first { $0.name.localizedCaseInsensitiveContains("body") }
            ?? textElements.max { $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height }
    }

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

extension KeyedDecodingContainer {
    /// Decodes `key`, returning `fallback` when the key is missing or malformed.
    func decoded<T: Decodable>(_ key: Key, default fallback: T) -> T {
        decodedOptional(key) ?? fallback
    }

    /// Decodes an optional `key`, treating malformed values as absent.
    func decodedOptional<T: Decodable>(_ key: Key) -> T? {
        (try? decodeIfPresent(T.self, forKey: key)) ?? nil
    }
}
