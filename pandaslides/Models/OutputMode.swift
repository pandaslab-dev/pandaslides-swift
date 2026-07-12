import Foundation

/// What the audience output is currently showing.
enum OutputMode: String, Codable, CaseIterable, Identifiable {
    case live
    case blackout
    case logo

    var id: String { rawValue }

    var title: String {
        switch self {
        case .live: "Live"
        case .blackout: "Blackout"
        case .logo: "Logo"
        }
    }
}
