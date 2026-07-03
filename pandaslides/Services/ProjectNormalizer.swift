import Foundation

enum ProjectNormalizer {
    static func normalized(_ project: PandaProject) -> PandaProject {
        var copy = project
        copy.schemaVersion = max(copy.schemaVersion, 2)
        copy.serviceItems = copy.serviceItems
            .enumerated()
            .map { itemIndex, item in
                var normalizedItem = item
                normalizedItem.orderIndex = itemIndex
                normalizedItem.slides = item.slides.enumerated().map { slideIndex, slide in
                    var normalizedSlide = slide
                    normalizedSlide.orderIndex = slideIndex
                    if normalizedSlide.design.elements.isEmpty {
                        let template = ProjectTemplates.defaultTemplate(for: item.type)
                        normalizedSlide.design = ProjectTemplates.design(
                            templateID: template,
                            title: normalizedSlide.title,
                            body: normalizedSlide.body,
                            footer: normalizedSlide.footer,
                            image: normalizedSlide.image
                        )
                    }
                    normalizedSlide.body = compatibilityBody(for: normalizedSlide)
                    if normalizedSlide.image == nil {
                        normalizedSlide.image = normalizedSlide.design.background.image
                    }
                    return normalizedSlide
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
            slides: slides.isEmpty ? [ProjectTemplates.slide(title: "Imported Slide", body: "", orderIndex: 0, templateID: "centerLyric")] : slides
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

    static func compatibilityBody(for slide: Slide) -> String {
        let textElements = slide.design.elements
            .filter { $0.visible }
            .sorted { $0.zIndex < $1.zIndex }
            .compactMap { element -> String? in
                if let text = element.text?.text.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
                    return text
                }
                if let lowerThird = element.lowerThird {
                    return [lowerThird.title, lowerThird.subtitle]
                        .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                        .joined(separator: "\n")
                }
                return nil
            }

        return textElements.first ?? slide.body
    }
}
