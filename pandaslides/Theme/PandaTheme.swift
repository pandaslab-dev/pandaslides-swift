import AppKit
import SwiftUI

enum AppAppearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var nsAppearance: NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

struct PandaTheme {
    let appBackground: Color
    let panelBackground: Color
    let panelSecondaryBackground: Color
    let panelHeaderBackground: Color
    let canvasBackground: Color
    let border: Color
    let separator: Color
    let primaryText: Color
    let secondaryText: Color
    let mutedText: Color
    let accent: Color
    let accentHover: Color
    let live: Color
    let blackout: Color
    let warning: Color
    let selection: Color
    let controlBackground: Color
    let inputBackground: Color

    static func current(for scheme: ColorScheme) -> PandaTheme {
        scheme == .dark ? dark : light
    }

    static let dark = PandaTheme(
        appBackground: Color(hex: "#080b10"),
        panelBackground: Color(hex: "#0d1119"),
        panelSecondaryBackground: Color(hex: "#111723"),
        panelHeaderBackground: Color(hex: "#151c29"),
        canvasBackground: Color(hex: "#05070a"),
        border: Color(hex: "#263143"),
        separator: Color(hex: "#1b2433"),
        primaryText: Color(hex: "#f3f6fb"),
        secondaryText: Color(hex: "#b6c0ce"),
        mutedText: Color(hex: "#758195"),
        accent: Color(hex: "#e0a134"),
        accentHover: Color(hex: "#f0b84a"),
        live: Color(hex: "#45c46b"),
        blackout: Color(hex: "#e34d4d"),
        warning: Color(hex: "#f2c94c"),
        selection: Color(hex: "#f0b84a").opacity(0.32),
        controlBackground: Color(hex: "#151c29"),
        inputBackground: Color(hex: "#0a0f17")
    )

    static let light = PandaTheme(
        appBackground: Color(hex: "#eceef2"),
        panelBackground: Color(hex: "#f7f7f5"),
        panelSecondaryBackground: Color(hex: "#eeeeea"),
        panelHeaderBackground: Color(hex: "#e4e6ea"),
        canvasBackground: Color(hex: "#d8dbe1"),
        border: Color(hex: "#c5c9d0"),
        separator: Color(hex: "#d7d9dd"),
        primaryText: Color(hex: "#20242b"),
        secondaryText: Color(hex: "#525a66"),
        mutedText: Color(hex: "#777f8c"),
        accent: Color(hex: "#b87812"),
        accentHover: Color(hex: "#d28d1d"),
        live: Color(hex: "#168743"),
        blackout: Color(hex: "#bd3131"),
        warning: Color(hex: "#9a6a10"),
        selection: Color(hex: "#d28d1d").opacity(0.24),
        controlBackground: Color(hex: "#ffffff"),
        inputBackground: Color(hex: "#fbfbfa")
    )
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)

        let red: UInt64
        let green: UInt64
        let blue: UInt64
        let alpha: UInt64

        switch cleaned.count {
        case 3:
            red = (value >> 8) * 17
            green = ((value >> 4) & 0xF) * 17
            blue = (value & 0xF) * 17
            alpha = 255
        case 6:
            red = value >> 16
            green = (value >> 8) & 0xFF
            blue = value & 0xFF
            alpha = 255
        case 8:
            red = value >> 24
            green = (value >> 16) & 0xFF
            blue = (value >> 8) & 0xFF
            alpha = value & 0xFF
        default:
            red = 0
            green = 0
            blue = 0
            alpha = 255
        }

        self.init(
            .sRGB,
            red: Double(red) / 255,
            green: Double(green) / 255,
            blue: Double(blue) / 255,
            opacity: Double(alpha) / 255
        )
    }
}
