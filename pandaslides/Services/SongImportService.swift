import Foundation

struct SongSection: Identifiable, Equatable {
    var id = UUID().uuidString
    var title: String
    var body: String

    var isChorusLike: Bool {
        let normalized = title.lowercased()
        return normalized.contains("chorus") || normalized.contains("tag") || normalized.contains("bridge")
    }
}

enum SongImportService {
    static func parseSections(from lyrics: String) -> [SongSection] {
        let lines = lyrics.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        var sections: [SongSection] = []
        var currentTitle: String?
        var currentBody: [String] = []

        func finishSection() {
            let body = currentBody
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
                .joined(separator: "\n")

            guard !body.isEmpty || currentTitle != nil else {
                currentBody.removeAll()
                return
            }

            sections.append(
                SongSection(
                    title: currentTitle ?? "Section \(sections.count + 1)",
                    body: body
                )
            )
            currentTitle = nil
            currentBody.removeAll()
        }

        for rawLine in lines {
            let line = rawLine.trimmingCharacters(in: .whitespaces)

            if line.isEmpty {
                finishSection()
                continue
            }

            if let heading = headingTitle(from: line) {
                finishSection()
                currentTitle = heading
            } else {
                currentBody.append(rawLine)
            }
        }

        finishSection()
        return sections
    }

    static func serviceItem(title: String, lyrics: String, orderIndex: Int) -> ServiceItem {
        let sections = parseSections(from: lyrics)
        let slides = sections.enumerated().map { index, section in
            ProjectTemplates.slide(
                title: section.title,
                body: section.body,
                orderIndex: index,
                templateID: section.isChorusLike ? "lowerLyric" : "centerLyric"
            )
        }

        return ServiceItem(
            title: title.isEmpty ? "Imported Song" : title,
            type: .song,
            orderIndex: orderIndex,
            subtitle: "\(slides.count) slides",
            slides: slides
        )
    }

    private static func headingTitle(from line: String) -> String? {
        if line.hasPrefix("[") && line.hasSuffix("]") {
            return String(line.dropFirst().dropLast()).trimmingCharacters(in: .whitespacesAndNewlines)
        }

        if line.hasSuffix(":") {
            let title = String(line.dropLast()).trimmingCharacters(in: .whitespacesAndNewlines)
            if title.count <= 32 && !title.contains(".") {
                return title
            }
        }

        return nil
    }
}
