import Foundation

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

struct WorkspaceState: Codable, Equatable {
    var selectedServiceItemID: String?
    var selectedSlideID: String?
    var queuedSlideID: String?
    var liveSlideID: String?
    var selectedElementID: String?
    var outputMode: OutputMode

    static let empty = WorkspaceState(
        selectedServiceItemID: nil,
        selectedSlideID: nil,
        queuedSlideID: nil,
        liveSlideID: nil,
        selectedElementID: nil,
        outputMode: .live
    )
}
