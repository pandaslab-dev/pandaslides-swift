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

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case body
        case orderIndex
        case footer
        case image
        case audio
        case design
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? "Slide"
        body = try container.decodeIfPresent(String.self, forKey: .body) ?? ""
        orderIndex = try container.decodeIfPresent(Int.self, forKey: .orderIndex) ?? 0
        footer = try container.decodeIfPresent(String.self, forKey: .footer)
        image = try container.decodeIfPresent(SlideMedia.self, forKey: .image)
        audio = try container.decodeIfPresent(SlideMedia.self, forKey: .audio)
        design = try container.decodeIfPresent(SlideDesign.self, forKey: .design) ?? SlideDesign.centeredLyric(text: body)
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
