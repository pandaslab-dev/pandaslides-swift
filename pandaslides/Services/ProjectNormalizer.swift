import Foundation

enum ProjectNormalizer {
    /// Repairs a project so array order is the source of truth: section and
    /// slide `orderIndex` values match their positions, element z-indexes are
    /// unique and compact, empty slides receive a default design, and each
    /// slide's compatibility `body` reflects its visible text.
    static func normalized(_ project: PandaProject) -> PandaProject {
        var copy = project
        copy.schemaVersion = max(copy.schemaVersion, 2)
        copy.serviceItems = copy.serviceItems
            .enumerated()
            .map { itemIndex, item in
                var normalizedItem = item
                normalizedItem.orderIndex = itemIndex
                normalizedItem.slides = item.slides.enumerated().map { slideIndex, slide in
                    normalized(slide, orderIndex: slideIndex, sectionType: item.type)
                }
                return normalizedItem
            }
        return copy
    }

    static func normalizedForSave(_ project: PandaProject) -> PandaProject {
        var copy = normalized(project)
        copy.updatedAt = Date()
        return copy
    }

    static func normalized(_ slide: Slide, orderIndex: Int, sectionType: ServiceItemType) -> Slide {
        var copy = slide
        copy.orderIndex = orderIndex
        if copy.design.elements.isEmpty {
            copy.design = ProjectTemplates.design(
                templateID: ProjectTemplates.defaultTemplate(for: sectionType),
                title: copy.title,
                body: copy.body,
                footer: copy.footer,
                image: copy.image
            )
        }
        copy.design.elements = compactedZIndexes(copy.design.elements)
        copy.body = compatibilityBody(for: copy)
        if copy.image == nil {
            copy.image = copy.design.background.image
        }
        return copy
    }

    /// Reassigns element z-indexes to 0...n-1 preserving paint order, so
    /// forward/backward moves always have a well-defined neighbor.
    static func compactedZIndexes(_ elements: [SlideElement]) -> [SlideElement] {
        let paintOrder = elements
            .enumerated()
            .sorted { lhs, rhs in
                lhs.element.zIndex == rhs.element.zIndex
                    ? lhs.offset < rhs.offset
                    : lhs.element.zIndex < rhs.element.zIndex
            }

        var byID: [String: Int] = [:]
        for (newZ, entry) in paintOrder.enumerated() {
            byID[entry.element.id] = newZ
        }

        return elements.map { element in
            var copy = element
            copy.zIndex = byID[element.id] ?? element.zIndex
            return copy
        }
    }

    static func project(from legacy: LegacyPandaSlidesDocument) -> PandaProject {
        if let serviceItems = legacy.serviceItems, !serviceItems.isEmpty {
            return normalized(
                PandaProject(
                    id: legacy.id ?? UUID().uuidString,
                    name: legacy.name ?? legacy.title ?? "Imported PandaSlides",
                    schemaVersion: 2,
                    kind: legacy.kind ?? .custom,
                    updatedAt: legacy.updatedAt ?? Date(),
                    serviceItems: serviceItems
                )
            )
        }

        let slides = (legacy.slides ?? []).enumerated().map { index, legacySlide in
            slide(from: legacySlide, orderIndex: index)
        }

        let item = ServiceItem(
            title: legacy.title ?? legacy.name ?? "Imported Slides",
            type: .custom,
            orderIndex: 0,
            slides: slides.isEmpty
                ? [ProjectTemplates.slide(title: "Imported Slide", body: "", orderIndex: 0, templateID: "centerLyric")]
                : slides
        )

        return normalized(
            PandaProject(
                id: legacy.id ?? UUID().uuidString,
                name: legacy.name ?? legacy.title ?? "Imported PandaSlides",
                schemaVersion: 2,
                kind: legacy.kind ?? .custom,
                updatedAt: legacy.updatedAt ?? Date(),
                serviceItems: [item]
            )
        )
    }

    static func slide(from legacy: LegacySlide, orderIndex: Int) -> Slide {
        let body = legacy.body ?? legacy.text ?? ""
        let prefix = legacy.emoji.map { "\($0) " } ?? ""
        return Slide(
            id: legacy.id ?? UUID().uuidString,
            title: legacy.title ?? "\(prefix)Slide \(orderIndex + 1)",
            body: body,
            orderIndex: legacy.orderIndex ?? orderIndex,
            footer: legacy.footer,
            image: legacy.image,
            audio: legacy.audio,
            design: ProjectTemplates.design(
                templateID: legacy.image == nil ? "centerLyric" : "imageBackgroundLyric",
                title: legacy.title ?? "Slide \(orderIndex + 1)",
                body: body,
                footer: legacy.footer,
                image: legacy.image
            )
        )
    }

    /// A plain-text summary of the slide for rundown rows, stage monitor
    /// text, and older readers of the file format.
    static func compatibilityBody(for slide: Slide) -> String {
        if let primary = slide.design.primaryTextElement?.text?.text,
           !primary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return primary
        }

        for element in slide.design.orderedElements where element.visible {
            if let text = element.text?.text.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
                return text
            }
            if let lowerThird = element.lowerThird {
                let combined = [lowerThird.title, lowerThird.subtitle]
                    .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                    .joined(separator: "\n")
                if !combined.isEmpty {
                    return combined
                }
            }
        }

        return slide.body
    }
}
