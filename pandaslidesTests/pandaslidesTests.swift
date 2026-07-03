//
//  pandaslidesTests.swift
//  pandaslidesTests
//
//  Created by panda on 7/3/26.
//

import Testing
import Foundation
@testable import PandaSlides

struct pandaslidesTests {

    @Test func blankProjectStartsEmpty() async throws {
        let project = ProjectTemplates.newBlankProject()

        #expect(project.kind == .blank)
        #expect(project.serviceItems.isEmpty)
    }

    @Test func demoProjectContainsDesignedEditableSlides() async throws {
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

    @Test func songImportSplitsHeadingsAndBlankLines() async throws {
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

    @Test func projectFileRoundTripsRichDesign() async throws {
        let project = ProjectTemplates.demoProject()
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(ProjectFileService.fileExtension)

        try ProjectFileService.save(project, to: url)
        let loaded = try ProjectFileService.loadProject(from: url)
        try? FileManager.default.removeItem(at: url)

        #expect(loaded.name == project.name)
        #expect(loaded.serviceItems.count == project.serviceItems.count)
        #expect(loaded.serviceItems[1].slides[0].design.elements.contains { $0.text != nil })
        #expect(loaded.serviceItems[1].slides[0].body.isEmpty == false)
    }

    @Test func legacyBodyOnlySlidesBecomeTextLayerSlides() async throws {
        let json = """
        {
          "name": "Legacy Import",
          "slides": [
            { "title": "Old Lyric", "body": "Amazing grace\\nHow sweet the sound", "footer": "Legacy" }
          ]
        }
        """
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(ProjectFileService.fileExtension)
        try json.data(using: .utf8)?.write(to: url)

        let project = try ProjectFileService.loadProject(from: url)
        try? FileManager.default.removeItem(at: url)

        let slide = try #require(project.serviceItems.first?.slides.first)
        #expect(slide.body == "Amazing grace\nHow sweet the sound")
        #expect(slide.design.elements.count >= 1)
        #expect(slide.design.elements.contains { $0.text?.text == "Amazing grace\nHow sweet the sound" })
    }

}
