import Foundation

struct SlideTemplate: Identifiable, Equatable {
    var id: String
    var name: String
    var subtitle: String
}

enum ProjectTemplates {
    static let templates: [SlideTemplate] = [
        SlideTemplate(id: "centerLyric", name: "Center Lyric", subtitle: "Large lyric centered with soft shadow"),
        SlideTemplate(id: "lowerLyric", name: "Lower Lyric", subtitle: "Lyric anchored low for motion or camera backgrounds"),
        SlideTemplate(id: "scriptureReading", name: "Scripture Reading", subtitle: "Reference, passage, and small footer label"),
        SlideTemplate(id: "sermonTitle", name: "Sermon Title", subtitle: "Bold title slide with subtitle"),
        SlideTemplate(id: "welcome", name: "Welcome", subtitle: "Warm gathering opener"),
        SlideTemplate(id: "announcement", name: "Announcement", subtitle: "Title, body, and clear visual hierarchy"),
        SlideTemplate(id: "closing", name: "Closing", subtitle: "Simple closing blessing or dismissal"),
        SlideTemplate(id: "minimalDark", name: "Minimal Dark", subtitle: "Clean black room-safe slide"),
        SlideTemplate(id: "warmAmber", name: "Warm Amber", subtitle: "Amber gradient with restrained accents"),
        SlideTemplate(id: "imageBackgroundLyric", name: "Image Background Lyric", subtitle: "Image-ready lyric design with dim overlay")
    ]

    static func template(named id: String?) -> SlideTemplate {
        templates.first(where: { $0.id == id }) ?? templates[0]
    }

    static func defaultTemplate(for type: ServiceItemType) -> String {
        switch type {
        case .welcome: "welcome"
        case .song: "centerLyric"
        case .scripture: "scriptureReading"
        case .message: "sermonTitle"
        case .announcement: "announcement"
        case .closing: "closing"
        case .custom: "minimalDark"
        }
    }

    static func slide(
        title: String,
        body: String,
        orderIndex: Int,
        templateID: String,
        footer: String? = nil,
        image: SlideMedia? = nil
    ) -> Slide {
        Slide(
            title: title,
            body: body,
            orderIndex: orderIndex,
            footer: footer,
            image: image,
            design: design(templateID: templateID, title: title, body: body, footer: footer, image: image)
        )
    }

    static func design(
        templateID: String,
        title: String,
        body: String,
        footer: String? = nil,
        image: SlideMedia? = nil
    ) -> SlideDesign {
        switch templateID {
        case "lowerLyric":
            return lowerLyric(title: title, body: body)
        case "scriptureReading":
            return scriptureReading(title: title, body: body, footer: footer)
        case "sermonTitle":
            return sermonTitle(title: title, body: body)
        case "welcome":
            return welcome(title: title, body: body)
        case "announcement":
            return announcement(title: title, body: body, footer: footer)
        case "closing":
            return closing(title: title, body: body)
        case "minimalDark":
            return minimalDark(title: title, body: body)
        case "warmAmber":
            return warmAmber(title: title, body: body)
        case "imageBackgroundLyric":
            return imageBackgroundLyric(title: title, body: body, image: image)
        default:
            return centerLyric(title: title, body: body)
        }
    }

    static func newBlankProject() -> PandaProject {
        return PandaProject(
            name: "Untitled PandaSlides",
            kind: .blank,
            serviceItems: []
        )
    }

    static func newSundayServiceProject() -> PandaProject {
        PandaProject(
            name: "Sunday Service",
            kind: .service,
            serviceItems: [
                ServiceItem(
                    title: "Welcome",
                    type: .welcome,
                    orderIndex: 0,
                    subtitle: "Doors and gathering",
                    slides: [
                        slide(title: "Welcome", body: "We are glad you are here", orderIndex: 0, templateID: "welcome"),
                        slide(title: "Connect", body: "Scan the QR code\nor visit the welcome table", orderIndex: 1, templateID: "announcement")
                    ]
                ),
                ServiceItem(
                    title: "Worship",
                    type: .song,
                    orderIndex: 1,
                    subtitle: "Opening song",
                    slides: [
                        slide(title: "Verse 1", body: "Your light breaks through the morning\nYour mercy wakes the room", orderIndex: 0, templateID: "centerLyric"),
                        slide(title: "Chorus", body: "We lift our eyes\nWe lift our song", orderIndex: 1, templateID: "lowerLyric")
                    ]
                ),
                ServiceItem(
                    title: "Scripture",
                    type: .scripture,
                    orderIndex: 2,
                    subtitle: "Reading",
                    slides: [
                        slide(title: "Psalm 96:1-2", body: "Sing to the Lord a new song;\nsing to the Lord, all the earth.\nSing to the Lord, praise his name.", orderIndex: 0, templateID: "scriptureReading", footer: "Psalm 96")
                    ]
                ),
                ServiceItem(
                    title: "Message",
                    type: .message,
                    orderIndex: 3,
                    subtitle: "Teaching",
                    slides: [
                        slide(title: "A People of Hope", body: "Week 3", orderIndex: 0, templateID: "sermonTitle")
                    ]
                ),
                ServiceItem(
                    title: "Closing",
                    type: .closing,
                    orderIndex: 4,
                    slides: [
                        slide(title: "Go In Peace", body: "You are loved\nand sent with purpose", orderIndex: 0, templateID: "closing")
                    ]
                )
            ]
        )
    }

    static func demoProject() -> PandaProject {
        PandaProject(
            name: "PandaSlides Demo Service",
            kind: .demo,
            serviceItems: [
                ServiceItem(
                    title: "Pre-Service",
                    type: .welcome,
                    orderIndex: 0,
                    subtitle: "House open",
                    slides: [
                        slide(title: "Welcome", body: "Welcome to New City Church", orderIndex: 0, templateID: "welcome"),
                        slide(title: "Today", body: "Worship\nScripture\nMessage\nPrayer", orderIndex: 1, templateID: "announcement", footer: "Service begins at 10:30")
                    ]
                ),
                ServiceItem(
                    title: "Song - Great Is The Morning",
                    type: .song,
                    orderIndex: 1,
                    subtitle: "Band",
                    slides: [
                        slide(title: "Verse 1", body: "Great is the morning\nBright with your mercy", orderIndex: 0, templateID: "centerLyric"),
                        slide(title: "Chorus", body: "We rise and sing\nYou are faithful", orderIndex: 1, templateID: "lowerLyric"),
                        slide(title: "Tag", body: "Faithful forever\nFaithful today", orderIndex: 2, templateID: "warmAmber")
                    ]
                ),
                ServiceItem(
                    title: "Scripture Reading",
                    type: .scripture,
                    orderIndex: 2,
                    subtitle: "Romans 15",
                    slides: [
                        slide(title: "Romans 15:13", body: "May the God of hope fill you with all joy and peace as you trust in him, so that you may overflow with hope.", orderIndex: 0, templateID: "scriptureReading", footer: "Romans 15:13")
                    ]
                ),
                ServiceItem(
                    title: "Message",
                    type: .message,
                    orderIndex: 3,
                    subtitle: "Series bumper",
                    slides: [
                        slide(title: "Rooted in Hope", body: "Part 2: Patience in the Waiting", orderIndex: 0, templateID: "sermonTitle"),
                        slide(title: "Reflection", body: "Where do you need courage this week?", orderIndex: 1, templateID: "minimalDark")
                    ]
                ),
                ServiceItem(
                    title: "Announcements",
                    type: .announcement,
                    orderIndex: 4,
                    slides: [
                        slide(title: "Community Lunch", body: "Today after service\nFellowship Hall", orderIndex: 0, templateID: "announcement", footer: "All are welcome"),
                        slide(title: "Serve Team Night", body: "Wednesday 6:30 PM\nDinner provided", orderIndex: 1, templateID: "announcement")
                    ]
                ),
                ServiceItem(
                    title: "Dismissal",
                    type: .closing,
                    orderIndex: 5,
                    slides: [
                        slide(title: "Blessing", body: "Grace and peace be with you", orderIndex: 0, templateID: "closing")
                    ]
                )
            ]
        )
    }

    private static func centerLyric(title: String, body: String) -> SlideDesign {
        SlideDesign(
            canvasSize: .widescreen,
            background: SlideBackground(
                kind: .gradient,
                solidColor: .darkCanvas,
                gradient: GradientBackground(startColor: RGBAColor(hex: "#05070b"), endColor: RGBAColor(hex: "#182235"), direction: .diagonal),
                image: nil,
                video: nil,
                blurAmount: 0,
                dimAmount: 0.08
            ),
            elements: [
                textElement("Lyric", .songLyricText, body, frame: CanvasFrame(x: 220, y: 318, width: 1480, height: 430), size: 82, weight: .semibold, alignment: .center, z: 10),
                accentLine(y: 800, z: 2)
            ],
            themeId: "centerLyric",
            safeAreaEnabled: true
        )
    }

    private static func lowerLyric(title: String, body: String) -> SlideDesign {
        SlideDesign(
            canvasSize: .widescreen,
            background: SlideBackground(
                kind: .gradient,
                solidColor: .charcoal,
                gradient: GradientBackground(startColor: RGBAColor(hex: "#081019"), endColor: RGBAColor(hex: "#111723"), direction: .vertical),
                image: nil,
                video: nil,
                blurAmount: 0,
                dimAmount: 0.2
            ),
            elements: [
                textElement("Lyric", .songLyricText, body, frame: CanvasFrame(x: 180, y: 610, width: 1560, height: 290), size: 72, weight: .bold, alignment: .center, z: 10),
                SlideElement(
                    name: "Bottom Wash",
                    kind: .shape,
                    frame: CanvasFrame(x: 0, y: 574, width: 1920, height: 506),
                    opacity: 0.66,
                    zIndex: 1,
                    shape: ShapeProperties(kind: .rectangle, fill: RGBAColor(red: 0, green: 0, blue: 0, alpha: 0.45), stroke: nil, strokeWidth: 0, cornerRadius: 0)
                )
            ],
            themeId: "lowerLyric",
            safeAreaEnabled: true
        )
    }

    private static func scriptureReading(title: String, body: String, footer: String?) -> SlideDesign {
        SlideDesign(
            canvasSize: .widescreen,
            background: SlideBackground(
                kind: .solid,
                solidColor: RGBAColor(hex: "#10151f"),
                gradient: nil,
                image: nil,
                video: nil,
                blurAmount: 0,
                dimAmount: 0
            ),
            elements: [
                textElement("Reference", .text, title, frame: CanvasFrame(x: 180, y: 122, width: 1560, height: 120), size: 52, weight: .bold, color: .amber, alignment: .left, z: 10),
                textElement("Scripture", .scriptureText, body, frame: CanvasFrame(x: 180, y: 282, width: 1450, height: 560), size: 56, weight: .medium, alignment: .left, z: 11),
                textElement("Footer", .text, footer ?? "Scripture", frame: CanvasFrame(x: 180, y: 908, width: 760, height: 80), size: 28, weight: .medium, color: RGBAColor(hex: "#aeb7c5"), alignment: .left, z: 12)
            ],
            themeId: "scriptureReading",
            safeAreaEnabled: true
        )
    }

    private static func sermonTitle(title: String, body: String) -> SlideDesign {
        SlideDesign(
            canvasSize: .widescreen,
            background: SlideBackground(
                kind: .gradient,
                solidColor: .charcoal,
                gradient: GradientBackground(startColor: RGBAColor(hex: "#16120d"), endColor: RGBAColor(hex: "#0b111b"), direction: .diagonal),
                image: nil,
                video: nil,
                blurAmount: 0,
                dimAmount: 0.08
            ),
            elements: [
                textElement("Title", .text, title, frame: CanvasFrame(x: 180, y: 326, width: 1560, height: 155), size: 92, weight: .heavy, alignment: .center, z: 10),
                textElement("Subtitle", .text, body, frame: CanvasFrame(x: 260, y: 510, width: 1400, height: 120), size: 42, weight: .medium, color: RGBAColor(hex: "#d5c4a3"), alignment: .center, z: 11),
                accentLine(y: 688, z: 3)
            ],
            themeId: "sermonTitle",
            safeAreaEnabled: true
        )
    }

    private static func welcome(title: String, body: String) -> SlideDesign {
        SlideDesign(
            canvasSize: .widescreen,
            background: SlideBackground(
                kind: .gradient,
                solidColor: RGBAColor(hex: "#121417"),
                gradient: GradientBackground(startColor: RGBAColor(hex: "#111723"), endColor: RGBAColor(hex: "#2b2114"), direction: .radialHint),
                image: nil,
                video: nil,
                blurAmount: 0,
                dimAmount: 0.04
            ),
            elements: [
                textElement("Title", .text, title, frame: CanvasFrame(x: 200, y: 300, width: 1520, height: 165), size: 104, weight: .heavy, alignment: .center, z: 10),
                textElement("Subtitle", .text, body, frame: CanvasFrame(x: 320, y: 500, width: 1280, height: 110), size: 44, weight: .medium, color: RGBAColor(hex: "#efe0c4"), alignment: .center, z: 11),
                accentLine(y: 660, z: 3)
            ],
            themeId: "welcome",
            safeAreaEnabled: true
        )
    }

    private static func announcement(title: String, body: String, footer: String?) -> SlideDesign {
        SlideDesign(
            canvasSize: .widescreen,
            background: SlideBackground(
                kind: .solid,
                solidColor: RGBAColor(hex: "#f0eee8"),
                gradient: nil,
                image: nil,
                video: nil,
                blurAmount: 0,
                dimAmount: 0
            ),
            elements: [
                SlideElement(
                    name: "Accent Block",
                    kind: .shape,
                    frame: CanvasFrame(x: 0, y: 0, width: 135, height: 1080),
                    zIndex: 1,
                    shape: ShapeProperties(kind: .rectangle, fill: .warmAmber, stroke: nil, strokeWidth: 0, cornerRadius: 0)
                ),
                textElement("Title", .text, title, frame: CanvasFrame(x: 245, y: 215, width: 1320, height: 150), size: 76, weight: .heavy, color: RGBAColor(hex: "#181b20"), alignment: .left, shadow: nil, z: 10),
                textElement("Body", .text, body, frame: CanvasFrame(x: 250, y: 405, width: 1240, height: 340), size: 54, weight: .medium, color: RGBAColor(hex: "#303640"), alignment: .left, shadow: nil, z: 11),
                textElement("Footer", .text, footer ?? "Announcement", frame: CanvasFrame(x: 250, y: 840, width: 900, height: 80), size: 30, weight: .semibold, color: RGBAColor(hex: "#88601f"), alignment: .left, shadow: nil, z: 12)
            ],
            themeId: "announcement",
            safeAreaEnabled: true
        )
    }

    private static func closing(title: String, body: String) -> SlideDesign {
        SlideDesign(
            canvasSize: .widescreen,
            background: SlideBackground(
                kind: .gradient,
                solidColor: .darkCanvas,
                gradient: GradientBackground(startColor: RGBAColor(hex: "#05070b"), endColor: RGBAColor(hex: "#0e1a16"), direction: .vertical),
                image: nil,
                video: nil,
                blurAmount: 0,
                dimAmount: 0.04
            ),
            elements: [
                textElement("Title", .text, title, frame: CanvasFrame(x: 260, y: 328, width: 1400, height: 140), size: 88, weight: .bold, alignment: .center, z: 10),
                textElement("Body", .text, body, frame: CanvasFrame(x: 310, y: 500, width: 1300, height: 185), size: 54, weight: .medium, color: RGBAColor(hex: "#cad6ce"), alignment: .center, z: 11)
            ],
            themeId: "closing",
            safeAreaEnabled: true
        )
    }

    private static func minimalDark(title: String, body: String) -> SlideDesign {
        SlideDesign(
            canvasSize: .widescreen,
            background: .minimalDark,
            elements: [
                textElement("Title", .text, title, frame: CanvasFrame(x: 240, y: 300, width: 1440, height: 125), size: 72, weight: .bold, alignment: .center, z: 10),
                textElement("Body", .text, body, frame: CanvasFrame(x: 310, y: 470, width: 1300, height: 250), size: 52, weight: .medium, color: RGBAColor(hex: "#d7dce7"), alignment: .center, z: 11)
            ],
            themeId: "minimalDark",
            safeAreaEnabled: true
        )
    }

    private static func warmAmber(title: String, body: String) -> SlideDesign {
        SlideDesign(
            canvasSize: .widescreen,
            background: SlideBackground(
                kind: .gradient,
                solidColor: RGBAColor(hex: "#25170b"),
                gradient: GradientBackground(startColor: RGBAColor(hex: "#0b0907"), endColor: RGBAColor(hex: "#5a3711"), direction: .diagonal),
                image: nil,
                video: nil,
                blurAmount: 0,
                dimAmount: 0.08
            ),
            elements: [
                textElement("Lyric", .songLyricText, body.isEmpty ? title : body, frame: CanvasFrame(x: 210, y: 340, width: 1500, height: 360), size: 78, weight: .bold, alignment: .center, z: 10)
            ],
            themeId: "warmAmber",
            safeAreaEnabled: true
        )
    }

    private static func imageBackgroundLyric(title: String, body: String, image: SlideMedia?) -> SlideDesign {
        SlideDesign(
            canvasSize: .widescreen,
            background: SlideBackground(
                kind: image == nil ? .gradient : .image,
                solidColor: .darkCanvas,
                gradient: GradientBackground(startColor: RGBAColor(hex: "#05070b"), endColor: RGBAColor(hex: "#1d2530"), direction: .diagonal),
                image: image,
                video: nil,
                blurAmount: 0,
                dimAmount: 0.48
            ),
            elements: [
                textElement("Lyric", .songLyricText, body, frame: CanvasFrame(x: 205, y: 560, width: 1510, height: 290), size: 70, weight: .bold, alignment: .center, z: 10)
            ],
            themeId: "imageBackgroundLyric",
            safeAreaEnabled: true
        )
    }

    private static func textElement(
        _ name: String,
        _ kind: SlideElementKind,
        _ text: String,
        frame: CanvasFrame,
        size: Double,
        weight: TextFontWeight,
        color: RGBAColor = .nearWhite,
        alignment: TextAlignmentValue,
        shadow: TextShadow? = .soft,
        z: Int
    ) -> SlideElement {
        var properties = TextElementProperties.lyric(text)
        properties.fontSize = size
        properties.weight = weight
        properties.textColor = color
        properties.alignment = alignment
        properties.shadow = shadow
        return SlideElement(name: name, kind: kind, frame: frame, zIndex: z, text: properties)
    }

    private static func accentLine(y: Double, z: Int) -> SlideElement {
        SlideElement(
            name: "Amber Accent",
            kind: .shape,
            frame: CanvasFrame(x: 760, y: y, width: 400, height: 8),
            opacity: 0.92,
            zIndex: z,
            shape: ShapeProperties(kind: .capsule, fill: .amber, stroke: nil, strokeWidth: 0, cornerRadius: 4)
        )
    }
}
