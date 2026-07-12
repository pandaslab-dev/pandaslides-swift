import Foundation

enum ProjectKind: String, Codable, CaseIterable, Identifiable {
    case blank
    case service
    case event
    case songSet
    case demo
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .blank: "Blank"
        case .service: "Service"
        case .event: "Event"
        case .songSet: "Song Set"
        case .demo: "Demo"
        case .custom: "Custom"
        }
    }
}

enum ServiceItemType: String, Codable, CaseIterable, Identifiable {
    case welcome
    case song
    case scripture
    case message
    case announcement
    case closing
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .welcome: "Welcome"
        case .song: "Song"
        case .scripture: "Scripture"
        case .message: "Message"
        case .announcement: "Announcement"
        case .closing: "Closing"
        case .custom: "Custom"
        }
    }

    var iconName: String {
        switch self {
        case .welcome: "hand.wave"
        case .song: "music.note"
        case .scripture: "text.book.closed"
        case .message: "mic"
        case .announcement: "megaphone"
        case .closing: "figure.walk.departure"
        case .custom: "square.stack.3d.up"
        }
    }
}

struct SlideMedia: Codable, Equatable {
    var dataUrl: String
    var name: String
    var mimeType: String
}

struct Slide: Codable, Identifiable, Equatable {
    var id: String
    var title: String
    var body: String
    var orderIndex: Int
    var footer: String?
    var image: SlideMedia?
    var audio: SlideMedia?
    var design: SlideDesign

    init(
        id: String = UUID().uuidString,
        title: String,
        body: String,
        orderIndex: Int,
        footer: String? = nil,
        image: SlideMedia? = nil,
        audio: SlideMedia? = nil,
        design: SlideDesign? = nil
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.orderIndex = orderIndex
        self.footer = footer
        self.image = image
        self.audio = audio
        self.design = design ?? SlideDesign.centeredLyric(text: body)
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.decoded(.id, default: UUID().uuidString)
        title = container.decoded(.title, default: "Slide")
        body = container.decoded(.body, default: "")
        orderIndex = container.decoded(.orderIndex, default: 0)
        footer = container.decodedOptional(.footer)
        image = container.decodedOptional(.image)
        audio = container.decodedOptional(.audio)
        design = container.decodedOptional(.design) ?? SlideDesign.centeredLyric(text: body)
    }
}

struct ServiceItem: Codable, Identifiable, Equatable {
    var id: String
    var title: String
    var type: ServiceItemType
    var orderIndex: Int
    var subtitle: String?
    var slides: [Slide]

    init(
        id: String = UUID().uuidString,
        title: String,
        type: ServiceItemType,
        orderIndex: Int,
        subtitle: String? = nil,
        slides: [Slide] = []
    ) {
        self.id = id
        self.title = title
        self.type = type
        self.orderIndex = orderIndex
        self.subtitle = subtitle
        self.slides = slides
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.decoded(.id, default: UUID().uuidString)
        title = container.decoded(.title, default: "Section")
        type = container.decoded(.type, default: .custom)
        orderIndex = container.decoded(.orderIndex, default: 0)
        subtitle = container.decodedOptional(.subtitle)
        slides = container.decoded(.slides, default: [])
    }
}

struct PandaProject: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var schemaVersion: Int
    var kind: ProjectKind
    var updatedAt: Date
    var serviceItems: [ServiceItem]

    init(
        id: String = UUID().uuidString,
        name: String,
        schemaVersion: Int = 2,
        kind: ProjectKind,
        updatedAt: Date = Date(),
        serviceItems: [ServiceItem] = []
    ) {
        self.id = id
        self.name = name
        self.schemaVersion = schemaVersion
        self.kind = kind
        self.updatedAt = updatedAt
        self.serviceItems = serviceItems
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // A missing `serviceItems` key means this is not a modern project file;
        // failing here routes the data to the legacy importer instead.
        serviceItems = try container.decode([ServiceItem].self, forKey: .serviceItems)
        id = container.decoded(.id, default: UUID().uuidString)
        name = container.decoded(.name, default: "Untitled PandaSlides")
        schemaVersion = container.decoded(.schemaVersion, default: 2)
        kind = container.decoded(.kind, default: .custom)
        updatedAt = container.decoded(.updatedAt, default: Date())
    }
}

struct FlattenedSlide: Identifiable, Equatable {
    var id: String { slide.id }
    var serviceItemID: String
    var serviceItemTitle: String
    var serviceItemType: ServiceItemType
    var slide: Slide
    var absoluteIndex: Int
}

struct LegacyPandaSlidesDocument: Codable {
    var id: String?
    var name: String?
    var title: String?
    var kind: ProjectKind?
    var updatedAt: Date?
    var serviceItems: [ServiceItem]?
    var slides: [LegacySlide]?
}

struct LegacySlide: Codable {
    var id: String?
    var title: String?
    var body: String?
    var text: String?
    var orderIndex: Int?
    var footer: String?
    var image: SlideMedia?
    var audio: SlideMedia?
    var emoji: String?
}
