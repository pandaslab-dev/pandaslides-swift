import Foundation
import Testing
@testable import PandaSlides

// MARK: - Templates and projects

struct ProjectTemplateTests {
    @Test func blankProjectStartsEmpty() {
        let project = ProjectTemplates.newBlankProject()

        #expect(project.kind == .blank)
        #expect(project.serviceItems.isEmpty)
    }

    @Test func demoProjectContainsDesignedEditableSlides() {
        let project = ProjectTemplates.demoProject()
        let slides = project.serviceItems.flatMap(\.slides)

        #expect(project.kind == .demo)
        #expect(project.serviceItems.count >= 6)
        #expect(slides.count >= 10)
        #expect(slides.allSatisfy { !$0.design.elements.isEmpty })
        #expect(slides.contains { slide in
            slide.design.elements.contains { $0.kind == .songLyricText && $0.text != nil }
        })
    }

    @Test func everyTemplateProducesElements() {
        for template in ProjectTemplates.templates {
            let design = ProjectTemplates.design(templateID: template.id, title: "Title", body: "Body")
            #expect(!design.elements.isEmpty, "template \(template.id) has no elements")
            #expect(design.themeId == template.id)
        }
    }
}

// MARK: - Normalization

struct NormalizerTests {
    @Test func orderIndexesFollowArrayOrder() {
        var project = ProjectTemplates.demoProject()
        project.serviceItems[0].orderIndex = 99
        project.serviceItems[0].slides[0].orderIndex = 42

        let normalized = ProjectNormalizer.normalized(project)

        #expect(normalized.serviceItems.enumerated().allSatisfy { $0.element.orderIndex == $0.offset })
        #expect(normalized.serviceItems[0].slides.enumerated().allSatisfy { $0.element.orderIndex == $0.offset })
    }

    @Test func zIndexesAreCompactedPreservingPaintOrder() {
        let elements = [
            SlideElement(name: "A", kind: .shape, frame: CanvasFrame(x: 0, y: 0, width: 100, height: 100), zIndex: 5),
            SlideElement(name: "B", kind: .shape, frame: CanvasFrame(x: 0, y: 0, width: 100, height: 100), zIndex: 5),
            SlideElement(name: "C", kind: .shape, frame: CanvasFrame(x: 0, y: 0, width: 100, height: 100), zIndex: 1)
        ]

        let compacted = ProjectNormalizer.compactedZIndexes(elements)
        let byName = Dictionary(uniqueKeysWithValues: compacted.map { ($0.name, $0.zIndex) })

        #expect(byName["C"] == 0)
        #expect(byName["A"] == 1)
        #expect(byName["B"] == 2)
    }

    @Test func compatibilityBodyPrefersPrimaryTextOverReference() {
        let slide = ProjectTemplates.slide(
            title: "Romans 15:13",
            body: "May the God of hope fill you",
            orderIndex: 0,
            templateID: "scriptureReading",
            footer: "Romans 15:13"
        )

        #expect(ProjectNormalizer.compatibilityBody(for: slide) == "May the God of hope fill you")
    }

    @Test func slidesWithoutElementsGetDefaultDesign() {
        var project = ProjectTemplates.demoProject()
        project.serviceItems[0].slides[0].design.elements = []

        let normalized = ProjectNormalizer.normalized(project)

        #expect(!normalized.serviceItems[0].slides[0].design.elements.isEmpty)
    }
}

// MARK: - File format

struct FileFormatTests {
    private func writeTemp(_ contents: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(ProjectFileService.fileExtension)
        try #require(contents.data(using: .utf8)).write(to: url)
        return url
    }

    @Test func projectFileRoundTripsRichDesign() throws {
        let project = ProjectTemplates.demoProject()
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(ProjectFileService.fileExtension)
        defer { try? FileManager.default.removeItem(at: url) }

        try ProjectFileService.save(project, to: url)
        let loaded = try ProjectFileService.loadProject(from: url)

        #expect(loaded.name == project.name)
        #expect(loaded.serviceItems.count == project.serviceItems.count)
        #expect(loaded.serviceItems[1].slides[0].design.elements.contains { $0.text != nil })
        #expect(loaded.serviceItems[1].slides[0].body.isEmpty == false)
    }

    @Test func emptyProjectRoundTripsWithoutBecomingLegacyImport() throws {
        let project = ProjectTemplates.newBlankProject()
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(ProjectFileService.fileExtension)
        defer { try? FileManager.default.removeItem(at: url) }

        try ProjectFileService.save(project, to: url)
        let loaded = try ProjectFileService.loadProject(from: url)

        #expect(loaded.name == project.name)
        #expect(loaded.kind == .blank)
        #expect(loaded.serviceItems.isEmpty)
    }

    @Test func legacyBodyOnlySlidesBecomeTextLayerSlides() throws {
        let url = try writeTemp("""
        {
          "name": "Legacy Import",
          "slides": [
            { "title": "Old Lyric", "body": "Amazing grace\\nHow sweet the sound", "footer": "Legacy" }
          ]
        }
        """)
        defer { try? FileManager.default.removeItem(at: url) }

        let project = try ProjectFileService.loadProject(from: url)
        let slide = try #require(project.serviceItems.first?.slides.first)

        #expect(slide.body == "Amazing grace\nHow sweet the sound")
        #expect(slide.design.elements.contains { $0.text?.text == "Amazing grace\nHow sweet the sound" })
    }

    @Test func missingDesignFieldsFallBackInsteadOfDroppingTheDesign() throws {
        // Elements missing rotation/opacity/visible and a background missing
        // blur/dim must decode with defaults, not silently lose the design.
        let url = try writeTemp("""
        {
          "id": "p1",
          "name": "Sparse",
          "schemaVersion": 2,
          "kind": "custom",
          "updatedAt": "2026-01-01T00:00:00Z",
          "serviceItems": [
            {
              "id": "s1",
              "title": "Section",
              "type": "song",
              "orderIndex": 0,
              "slides": [
                {
                  "id": "sl1",
                  "title": "Slide",
                  "body": "",
                  "orderIndex": 0,
                  "design": {
                    "canvasSize": { "width": 1920, "height": 1080 },
                    "background": { "kind": "solid", "solidColor": { "red": 0, "green": 0, "blue": 0, "alpha": 1 } },
                    "elements": [
                      {
                        "id": "e1",
                        "name": "Lyric",
                        "kind": "songLyricText",
                        "frame": { "x": 100, "y": 100, "width": 800, "height": 300 },
                        "zIndex": 3,
                        "text": { "text": "Hello" }
                      }
                    ]
                  }
                }
              ]
            }
          ]
        }
        """)
        defer { try? FileManager.default.removeItem(at: url) }

        let project = try ProjectFileService.loadProject(from: url)
        let slide = try #require(project.serviceItems.first?.slides.first)
        let element = try #require(slide.design.elements.first)

        #expect(element.text?.text == "Hello")
        #expect(element.opacity == 1)
        #expect(element.visible)
        #expect(element.rotation == 0)
        #expect(slide.design.background.dimAmount == 0)
        #expect(slide.body == "Hello")
    }

    @Test func unrecognizedJSONThrowsUnsupportedFormat() throws {
        let url = try writeTemp("{ \"totally\": \"unrelated\" }")
        defer { try? FileManager.default.removeItem(at: url) }

        #expect(throws: ProjectFileError.self) {
            try ProjectFileService.loadProject(from: url)
        }
    }
}

// MARK: - Song import

struct SongImportTests {
    @Test func splitsHeadingsAndBlankLines() {
        let lyrics = """
        [Verse 1]
        Line one
        Line two

        Chorus:
        Bigger line
        Another line
        """

        let sections = SongImportService.parseSections(from: lyrics)

        #expect(sections.count == 2)
        #expect(sections[0].title == "Verse 1")
        #expect(sections[0].body == "Line one\nLine two")
        #expect(sections[1].title == "Chorus")
        #expect(sections[1].isChorusLike)
    }

    @Test func lyricsWithoutHeadingsSplitOnBlankLines() {
        let sections = SongImportService.parseSections(from: "First block\r\nStill first\r\n\r\nSecond block")

        #expect(sections.count == 2)
        #expect(sections[0].body == "First block\nStill first")
        #expect(sections[1].body == "Second block")
    }

    @Test func serviceItemUsesSongTypeAndSlideCount() {
        let item = SongImportService.serviceItem(title: "Great Hymn", lyrics: "[Verse]\nA\n\n[Chorus]\nB", orderIndex: 3)

        #expect(item.type == .song)
        #expect(item.title == "Great Hymn")
        #expect(item.slides.count == 2)
        #expect(item.orderIndex == 3)
    }
}

// MARK: - Undo

struct UndoRedoStoreTests {
    @Test func continuousEditsWithSameTokenCoalesce() {
        let store = UndoRedoStore()
        var project = ProjectTemplates.newBlankProject()

        store.register(project, token: "typing")
        project.name = "A"
        store.register(project, token: "typing")
        project.name = "AB"
        store.register(project, token: "typing")
        project.name = "ABC"

        let undone = store.undo(current: project)
        #expect(undone?.name == "Untitled PandaSlides")
        #expect(!store.canUndo)
    }

    @Test func differentTokensCreateSeparateSteps() {
        let store = UndoRedoStore()
        var project = ProjectTemplates.newBlankProject()

        store.register(project, token: "first")
        project.name = "A"
        store.register(project, token: "second")
        project.name = "B"

        #expect(store.undo(current: project)?.name == "A")
        #expect(store.undo(current: project)?.name == "Untitled PandaSlides")
    }

    @Test func breakCoalescingStartsANewStep() {
        let store = UndoRedoStore()
        var project = ProjectTemplates.newBlankProject()

        store.register(project, token: "drag")
        project.name = "moved once"
        store.breakCoalescing()
        store.register(project, token: "drag")
        project.name = "moved twice"

        #expect(store.undo(current: project)?.name == "moved once")
        #expect(store.canUndo)
    }

    @Test func newEditClearsRedoStack() {
        let store = UndoRedoStore()
        var project = ProjectTemplates.newBlankProject()

        store.register(project)
        project.name = "A"
        _ = store.undo(current: project)
        #expect(store.canRedo)

        store.register(project)
        #expect(!store.canRedo)
    }
}

// MARK: - Workspace state

@MainActor
struct WorkspaceStoreTests {
    private func demoStore() -> WorkspaceStore {
        WorkspaceStore(project: ProjectTemplates.demoProject())
    }

    @Test func initialSelectionQueuesAndArmsFirstSlide() {
        let store = demoStore()

        #expect(store.selectedSlideID == store.flattenedSlides.first?.slide.id)
        #expect(store.queuedSlideID == store.selectedSlideID)
        #expect(store.liveSlideID == store.selectedSlideID)
        #expect(store.selectedElementID != nil)
    }

    @Test func queueNextThenGoLiveAdvancesLive() {
        let store = demoStore()
        let secondID = store.flattenedSlides[1].slide.id

        store.queueNext()
        #expect(store.queuedSlideID == secondID)
        #expect(store.liveSlideID == store.flattenedSlides[0].slide.id)

        store.goLive()
        #expect(store.liveSlideID == secondID)
        #expect(store.outputMode == .live)
    }

    @Test func nextLiveCrossesSectionBoundaries() {
        let store = demoStore()
        let sectionOfSlide = { (id: String?) in
            store.flattenedSlides.first { $0.slide.id == id }?.serviceItemID
        }
        let firstSectionSlides = store.project.serviceItems[0].slides.count

        for _ in 0..<firstSectionSlides {
            store.nextLive()
        }

        #expect(sectionOfSlide(store.liveSlideID) == store.project.serviceItems[1].id)
    }

    @Test func blackoutTogglesAndGoLiveRestores() {
        let store = demoStore()

        store.toggleBlackout()
        #expect(store.outputMode == .blackout)
        store.toggleBlackout()
        #expect(store.outputMode == .live)

        store.toggleLogo()
        #expect(store.outputMode == .logo)
        store.goLive()
        #expect(store.outputMode == .live)
    }

    @Test func deletingTheLiveSlideMovesLiveToANeighbor() {
        let store = demoStore()
        let firstID = store.flattenedSlides[0].slide.id
        let secondID = store.flattenedSlides[1].slide.id

        store.deleteSlide(firstID)

        #expect(store.liveSlideID == secondID)
        #expect(store.selectedSlideID == secondID)
        #expect(store.flattenedSlides.allSatisfy { $0.slide.id != firstID })
    }

    @Test func undoRestoresDeletedSlide() {
        let store = demoStore()
        let originalCount = store.flattenedSlides.count
        let firstID = store.flattenedSlides[0].slide.id

        store.deleteSlide(firstID)
        #expect(store.flattenedSlides.count == originalCount - 1)

        store.undo()
        #expect(store.flattenedSlides.count == originalCount)
        #expect(store.flattenedSlides[0].slide.id == firstID)
    }

    @Test func renameKeepsTemplateTitleElementInSync() {
        let store = demoStore()
        let messageSection = store.project.serviceItems.first { $0.type == .message }!
        store.selectSlide(messageSection.slides[0].id)

        store.renameSelectedSlide("New Series Title")

        let slide = store.selectedSlide!
        #expect(slide.title == "New Series Title")
        #expect(slide.design.elements.contains { $0.text?.text == "New Series Title" })
    }

    @Test func renameLeavesCustomizedCanvasTextAlone() {
        let store = demoStore()
        let messageSection = store.project.serviceItems.first { $0.type == .message }!
        store.selectSlide(messageSection.slides[0].id)

        let titleElementID = store.selectedSlide!.design.elements
            .first { $0.name.localizedCaseInsensitiveContains("title") }!.id
        store.updateElement(titleElementID) { $0.text?.text = "Customized" }

        store.renameSelectedSlide("Rundown Label")

        let slide = store.selectedSlide!
        #expect(slide.title == "Rundown Label")
        #expect(slide.design.elements.contains { $0.text?.text == "Customized" })
    }

    @Test func moveElementForwardSwapsPaintOrder() {
        let store = demoStore()
        store.addShapeLayer()
        let shapeID = store.selectedElementID!
        let topBefore = store.selectedSlide!.design.orderedElements.last?.id
        #expect(topBefore == shapeID)

        store.moveSelectedElement(forward: false)
        let orderAfter = store.selectedSlide!.design.orderedElements
        #expect(orderAfter.last?.id != shapeID)

        store.moveSelectedElement(forward: true)
        #expect(store.selectedSlide!.design.orderedElements.last?.id == shapeID)
    }

    @Test func duplicateSlideGivesElementsFreshIdentity() {
        let store = demoStore()
        let originalElementIDs = Set(store.selectedSlide!.design.elements.map(\.id))

        store.duplicateSlide()

        let duplicated = store.selectedSlide!
        #expect(duplicated.title.hasSuffix("Copy"))
        #expect(originalElementIDs.isDisjoint(with: duplicated.design.elements.map(\.id)))
    }

    @Test func importSongAppendsSelectedSection() {
        let store = demoStore()
        let sectionCount = store.project.serviceItems.count

        store.importSong(title: "New Song", lyrics: "[Verse]\nLine\n\n[Chorus]\nLine")

        #expect(store.project.serviceItems.count == sectionCount + 1)
        #expect(store.selectedServiceItemID == store.project.serviceItems.last?.id)
        #expect(store.project.serviceItems.last?.slides.count == 2)
    }
}
