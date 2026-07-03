import AppKit
import Foundation
import UniformTypeIdentifiers

enum ProjectFileError: LocalizedError {
    case unableToRead
    case unableToWrite
    case unsupportedFormat

    var errorDescription: String? {
        switch self {
        case .unableToRead: "PandaSlides could not read that file."
        case .unableToWrite: "PandaSlides could not save the project."
        case .unsupportedFormat: "That file does not look like a PandaSlides project."
        }
    }
}

enum ProjectFileService {
    static let fileExtension = "pandaslides"
    static let projectType = UTType(filenameExtension: fileExtension) ?? .json

    static func loadProject(from url: URL) throws -> PandaProject {
        let didAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }

        guard let data = try? Data(contentsOf: url) else {
            throw ProjectFileError.unableToRead
        }

        let decoder = makeDecoder()

        if let project = try? decoder.decode(PandaProject.self, from: data), !project.serviceItems.isEmpty {
            return ProjectNormalizer.normalized(project)
        }

        if let legacy = try? decoder.decode(LegacyPandaSlidesDocument.self, from: data) {
            return ProjectNormalizer.project(from: legacy)
        }

        throw ProjectFileError.unsupportedFormat
    }

    static func save(_ project: PandaProject, to url: URL) throws {
        let didAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }

        let normalized = ProjectNormalizer.normalizedForSave(project)
        let encoder = makeEncoder()
        let data = try encoder.encode(normalized)

        do {
            try data.write(to: url, options: .atomic)
        } catch {
            throw ProjectFileError.unableToWrite
        }
    }

    static func media(from url: URL) throws -> SlideMedia {
        let didAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }

        let data = try Data(contentsOf: url)
        let mimeType = UTType(filenameExtension: url.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
        let encoded = data.base64EncodedString()

        return SlideMedia(
            dataUrl: "data:\(mimeType);base64,\(encoded)",
            name: url.lastPathComponent,
            mimeType: mimeType
        )
    }

    private static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    private static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

extension NSOpenPanel {
    static func pandaProjectOpenPanel() -> NSOpenPanel {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [ProjectFileService.projectType, .json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.title = "Open PandaSlides Project"
        return panel
    }

    static func pandaImageOpenPanel() -> NSOpenPanel {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.title = "Choose Image"
        return panel
    }
}

extension NSSavePanel {
    static func pandaProjectSavePanel(defaultName: String) -> NSSavePanel {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [ProjectFileService.projectType]
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = defaultName.hasSuffix(".\(ProjectFileService.fileExtension)")
            ? defaultName
            : "\(defaultName).\(ProjectFileService.fileExtension)"
        panel.title = "Save PandaSlides Project"
        return panel
    }
}
