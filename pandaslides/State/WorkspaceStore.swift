import AppKit
import Foundation
import SwiftUI

@MainActor
final class WorkspaceStore: ObservableObject {
    @Published var project: PandaProject
    @Published var selectedServiceItemID: String?
    @Published var selectedSlideID: String?
    @Published var queuedSlideID: String?
    @Published var liveSlideID: String?
    @Published var selectedElementID: String?
    @Published var outputMode: OutputMode = .live
    @Published var currentFileURL: URL?
    @Published var hasUnsavedChanges = false
    @Published var recentProjects: [RecentProject] = []
    @Published var isStartPanelPresented = false
    @Published var isSongImportPresented = false
    @Published var errorMessage: String?

    private let undoStore = UndoRedoStore()

    init(project: PandaProject = ProjectTemplates.newBlankProject()) {
        self.project = ProjectNormalizer.normalized(project)
        recentProjects = RecentProjectsStore.load()
        selectFirstSlide()
        queuedSlideID = selectedSlideID
        liveSlideID = selectedSlideID
    }

    var flattenedSlides: [FlattenedSlide] {
        var index = 0
        var slides: [FlattenedSlide] = []
        for item in project.serviceItems.sorted(by: { $0.orderIndex < $1.orderIndex }) {
            for slide in item.slides.sorted(by: { $0.orderIndex < $1.orderIndex }) {
                slides.append(
                    FlattenedSlide(
                        serviceItemID: item.id,
                        serviceItemTitle: item.title,
                        serviceItemType: item.type,
                        slide: slide,
                        absoluteIndex: index
                    )
                )
                index += 1
            }
        }
        return slides
    }

    var selectedSlide: Slide? {
        slide(withID: selectedSlideID)
    }

    var queuedSlide: Slide? {
        slide(withID: queuedSlideID)
    }

    var liveSlide: Slide? {
        slide(withID: liveSlideID)
    }

    var nextSlide: Slide? {
        guard let liveSlideID,
              let currentIndex = flattenedSlides.firstIndex(where: { $0.slide.id == liveSlideID }) else {
            return flattenedSlides.first?.slide
        }
        return flattenedSlides[safe: currentIndex + 1]?.slide
    }

    var selectedElement: SlideElement? {
        guard let slide = selectedSlide,
              let selectedElementID else {
            return nil
        }
        return slide.design.elements.first(where: { $0.id == selectedElementID })
    }

    var canUndo: Bool { undoStore.canUndo }
    var canRedo: Bool { undoStore.canRedo }

    func showStartPanel() {
        isStartPanelPresented = true
    }

    func newBlankProject() {
        load(project: ProjectTemplates.newBlankProject(), fileURL: nil)
    }

    func newSundayServiceProject() {
        load(project: ProjectTemplates.newSundayServiceProject(), fileURL: nil)
    }

    func loadDemoProject() {
        load(project: ProjectTemplates.demoProject(), fileURL: nil)
    }

    func updateProjectName(_ name: String) {
        editProject { project in
            project.name = name
        }
    }

    func openProjectWithPanel() {
        let panel = NSOpenPanel.pandaProjectOpenPanel()
        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }
        openProject(from: url)
    }

    func openProject(from url: URL) {
        do {
            let loaded = try ProjectFileService.loadProject(from: url)
            load(project: loaded, fileURL: url)
            recentProjects = RecentProjectsStore.add(url: url, projectName: loaded.name)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func saveProject() {
        guard let currentFileURL else {
            saveProjectAs()
            return
        }

        do {
            try ProjectFileService.save(project, to: currentFileURL)
            project = ProjectNormalizer.normalizedForSave(project)
            hasUnsavedChanges = false
            recentProjects = RecentProjectsStore.add(url: currentFileURL, projectName: project.name)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func saveProjectAs() {
        let defaultName = project.name.isEmpty ? "PandaSlides" : project.name
        let panel = NSSavePanel.pandaProjectSavePanel(defaultName: defaultName)
        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }
        currentFileURL = url
        saveProject()
    }

    func undo() {
        guard let previous = undoStore.undo(current: project) else {
            return
        }
        project = previous
        repairSelection()
        hasUnsavedChanges = true
    }

    func redo() {
        guard let next = undoStore.redo(current: project) else {
            return
        }
        project = next
        repairSelection()
        hasUnsavedChanges = true
    }

    func selectSlide(_ slideID: String, queue: Bool = true) {
        selectedSlideID = slideID
        selectedElementID = nil
        selectedServiceItemID = flattenedSlides.first(where: { $0.slide.id == slideID })?.serviceItemID
        if queue {
            queuedSlideID = slideID
        }
    }

    func queueSlide(_ slideID: String?) {
        guard let slideID else {
            return
        }
        queuedSlideID = slideID
    }

    func goLive() {
        if queuedSlideID == nil {
            queuedSlideID = selectedSlideID ?? flattenedSlides.first?.slide.id
        }
        liveSlideID = queuedSlideID
        outputMode = .live
    }

    func nextLive() {
        guard let target = neighborSlide(from: liveSlideID ?? selectedSlideID, offset: 1) ?? flattenedSlides.first?.slide else {
            return
        }
        selectedSlideID = target.id
        queuedSlideID = target.id
        liveSlideID = target.id
        outputMode = .live
    }

    func previousLive() {
        guard let target = neighborSlide(from: liveSlideID ?? selectedSlideID, offset: -1) ?? flattenedSlides.first?.slide else {
            return
        }
        selectedSlideID = target.id
        queuedSlideID = target.id
        liveSlideID = target.id
        outputMode = .live
    }

    func queueNext() {
        let anchor = queuedSlideID ?? liveSlideID ?? selectedSlideID
        guard let target = neighborSlide(from: anchor, offset: 1) else {
            return
        }
        selectSlide(target.id, queue: true)
    }

    func queuePrevious() {
        let anchor = queuedSlideID ?? liveSlideID ?? selectedSlideID
        guard let target = neighborSlide(from: anchor, offset: -1) else {
            return
        }
        selectSlide(target.id, queue: true)
    }

    func toggleBlackout() {
        outputMode = outputMode == .blackout ? .live : .blackout
    }

    func toggleLogo() {
        outputMode = outputMode == .logo ? .live : .logo
    }

    func addServiceItem(type: ServiceItemType = .custom) {
        editProject { project in
            let item = ServiceItem(
                title: type == .custom ? "New Section" : type.title,
                type: type,
                orderIndex: project.serviceItems.count,
                slides: [
                    ProjectTemplates.slide(
                        title: "New Slide",
                        body: "",
                        orderIndex: 0,
                        templateID: ProjectTemplates.defaultTemplate(for: type)
                    )
                ]
            )
            project.serviceItems.append(item)
            selectedServiceItemID = item.id
            selectedSlideID = item.slides.first?.id
            queuedSlideID = selectedSlideID
        }
    }

    func updateServiceItem(_ serviceItemID: String, update: (inout ServiceItem) -> Void) {
        editProject { project in
            guard let index = project.serviceItems.firstIndex(where: { $0.id == serviceItemID }) else {
                return
            }
            update(&project.serviceItems[index])
        }
    }

    func deleteSelectedServiceItem() {
        guard let selectedServiceItemID else {
            return
        }

        editProject { project in
            project.serviceItems.removeAll { $0.id == selectedServiceItemID }
            for index in project.serviceItems.indices {
                project.serviceItems[index].orderIndex = index
            }
            let firstSlide = project.serviceItems.first?.slides.first
            self.selectedServiceItemID = project.serviceItems.first?.id
            self.selectedSlideID = firstSlide?.id
            self.queuedSlideID = firstSlide?.id
            if self.liveSlideID == nil || self.liveSlideID == firstSlide?.id {
                self.liveSlideID = firstSlide?.id
            }
        }
    }

    func moveSelectedServiceItem(delta: Int) {
        guard let selectedServiceItemID,
              let currentIndex = project.serviceItems.firstIndex(where: { $0.id == selectedServiceItemID }) else {
            return
        }

        let targetIndex = currentIndex + delta
        guard project.serviceItems.indices.contains(targetIndex) else {
            return
        }

        editProject { project in
            project.serviceItems.swapAt(currentIndex, targetIndex)
            for index in project.serviceItems.indices {
                project.serviceItems[index].orderIndex = index
            }
        }
    }

    func addSlide() {
        let itemID = selectedServiceItemID ?? project.serviceItems.first?.id
        guard let itemID,
              let item = project.serviceItems.first(where: { $0.id == itemID }) else {
            addServiceItem()
            return
        }

        editProject { project in
            guard let itemIndex = project.serviceItems.firstIndex(where: { $0.id == itemID }) else {
                return
            }

            let slide = ProjectTemplates.slide(
                title: "New Slide",
                body: "",
                orderIndex: item.slides.count,
                templateID: ProjectTemplates.defaultTemplate(for: item.type)
            )
            project.serviceItems[itemIndex].slides.append(slide)
            selectedServiceItemID = itemID
            selectedSlideID = slide.id
            queuedSlideID = slide.id
        }
    }

    func duplicateSelectedSlide() {
        guard let selectedSlideID else {
            return
        }

        editProject { project in
            for itemIndex in project.serviceItems.indices {
                guard let slideIndex = project.serviceItems[itemIndex].slides.firstIndex(where: { $0.id == selectedSlideID }) else {
                    continue
                }

                var duplicate = project.serviceItems[itemIndex].slides[slideIndex]
                duplicate.id = UUID().uuidString
                duplicate.title += " Copy"
                duplicate.orderIndex = slideIndex + 1
                project.serviceItems[itemIndex].slides.insert(duplicate, at: slideIndex + 1)
                reindexSlides(in: &project.serviceItems[itemIndex])
                self.selectedSlideID = duplicate.id
                self.queuedSlideID = duplicate.id
                return
            }
        }
    }

    func deleteSelectedSlide() {
        guard let selectedSlideID else {
            return
        }

        editProject { project in
            for itemIndex in project.serviceItems.indices {
                guard let slideIndex = project.serviceItems[itemIndex].slides.firstIndex(where: { $0.id == selectedSlideID }) else {
                    continue
                }

                project.serviceItems[itemIndex].slides.remove(at: slideIndex)
                reindexSlides(in: &project.serviceItems[itemIndex])
                let replacement = project.serviceItems[itemIndex].slides[safe: min(slideIndex, project.serviceItems[itemIndex].slides.count - 1)]
                    ?? project.serviceItems.flatMap(\.slides).first
                self.selectedSlideID = replacement?.id
                self.queuedSlideID = replacement?.id
                if self.liveSlideID == selectedSlideID {
                    self.liveSlideID = replacement?.id
                }
                return
            }
        }
    }

    func moveSelectedSlide(delta: Int) {
        guard let selectedSlideID else {
            return
        }

        editProject { project in
            for itemIndex in project.serviceItems.indices {
                guard let currentIndex = project.serviceItems[itemIndex].slides.firstIndex(where: { $0.id == selectedSlideID }) else {
                    continue
                }

                let targetIndex = currentIndex + delta
                guard project.serviceItems[itemIndex].slides.indices.contains(targetIndex) else {
                    return
                }
                project.serviceItems[itemIndex].slides.swapAt(currentIndex, targetIndex)
                reindexSlides(in: &project.serviceItems[itemIndex])
                return
            }
        }
    }

    func importSong(title: String, lyrics: String) {
        let trimmedLyrics = lyrics.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedLyrics.isEmpty else {
            return
        }

        editProject { project in
            let item = SongImportService.serviceItem(
                title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                lyrics: trimmedLyrics,
                orderIndex: project.serviceItems.count
            )
            project.serviceItems.append(item)
            selectedServiceItemID = item.id
            selectedSlideID = item.slides.first?.id
            queuedSlideID = selectedSlideID
        }
    }

    func updateSelectedSlide(_ update: (inout Slide) -> Void) {
        guard let selectedSlideID else {
            return
        }

        editProject { project in
            for itemIndex in project.serviceItems.indices {
                guard let slideIndex = project.serviceItems[itemIndex].slides.firstIndex(where: { $0.id == selectedSlideID }) else {
                    continue
                }
                update(&project.serviceItems[itemIndex].slides[slideIndex])
                project.serviceItems[itemIndex].slides[slideIndex].body = ProjectNormalizer.compatibilityBody(for: project.serviceItems[itemIndex].slides[slideIndex])
                return
            }
        }
    }

    func applyTemplateToSelectedSlide(_ templateID: String) {
        updateSelectedSlide { slide in
            slide.design = ProjectTemplates.design(
                templateID: templateID,
                title: slide.title,
                body: slide.body,
                footer: slide.footer,
                image: slide.image
            )
            slide.design.themeId = templateID
            selectedElementID = slide.design.elements.first(where: { $0.text != nil })?.id
        }
    }

    func addTextLayer(kind: SlideElementKind = .text) {
        updateSelectedSlide { slide in
            let zIndex = (slide.design.elements.map(\.zIndex).max() ?? 0) + 1
            let label: String
            let defaultText: String
            switch kind {
            case .scriptureText:
                label = "Scripture"
                defaultText = "Scripture text"
            case .songLyricText:
                label = "Lyric"
                defaultText = "Lyric text"
            default:
                label = "Text"
                defaultText = "New text"
            }

            let element = SlideElement(
                name: label,
                kind: kind,
                frame: CanvasFrame(x: 360, y: 370, width: 1200, height: 240),
                zIndex: zIndex,
                text: TextElementProperties.lyric(defaultText)
            )
            slide.design.elements.append(element)
            selectedElementID = element.id
        }
    }

    func addShapeLayer() {
        updateSelectedSlide { slide in
            let zIndex = (slide.design.elements.map(\.zIndex).max() ?? 0) + 1
            let element = SlideElement(
                name: "Shape",
                kind: .shape,
                frame: CanvasFrame(x: 420, y: 420, width: 1080, height: 190),
                opacity: 0.55,
                zIndex: zIndex,
                shape: ShapeProperties(
                    kind: .rectangle,
                    fill: RGBAColor(red: 0, green: 0, blue: 0, alpha: 0.45),
                    stroke: .amber,
                    strokeWidth: 0,
                    cornerRadius: 16
                )
            )
            slide.design.elements.append(element)
            selectedElementID = element.id
        }
    }

    func addImageLayerWithPanel() {
        let panel = NSOpenPanel.pandaImageOpenPanel()
        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }

        do {
            let media = try ProjectFileService.media(from: url)
            updateSelectedSlide { slide in
                let zIndex = (slide.design.elements.map(\.zIndex).max() ?? 0) + 1
                let element = SlideElement(
                    name: media.name,
                    kind: .image,
                    frame: CanvasFrame(x: 360, y: 220, width: 1200, height: 675),
                    zIndex: zIndex,
                    image: media
                )
                slide.design.elements.append(element)
                selectedElementID = element.id
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func setBackgroundImageWithPanel() {
        let panel = NSOpenPanel.pandaImageOpenPanel()
        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }

        do {
            let media = try ProjectFileService.media(from: url)
            updateSelectedSlide { slide in
                slide.image = media
                slide.design.background.kind = .image
                slide.design.background.image = media
                slide.design.background.dimAmount = max(slide.design.background.dimAmount, 0.35)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func updateSelectedElement(_ update: (inout SlideElement) -> Void) {
        guard let selectedElementID else {
            return
        }

        updateSelectedSlide { slide in
            guard let index = slide.design.elements.firstIndex(where: { $0.id == selectedElementID }) else {
                return
            }
            update(&slide.design.elements[index])
        }
    }

    func deleteSelectedElement() {
        guard let selectedElementID else {
            return
        }

        updateSelectedSlide { slide in
            slide.design.elements.removeAll { $0.id == selectedElementID }
            self.selectedElementID = slide.design.elements.sorted { $0.zIndex > $1.zIndex }.first?.id
        }
    }

    func duplicateSelectedElement() {
        guard let selectedElementID else {
            return
        }

        updateSelectedSlide { slide in
            guard let element = slide.design.elements.first(where: { $0.id == selectedElementID }) else {
                return
            }
            var duplicate = element
            duplicate.id = UUID().uuidString
            duplicate.name += " Copy"
            duplicate.frame = duplicate.frame.offsetBy(dx: 42, dy: 42)
            duplicate.zIndex = (slide.design.elements.map(\.zIndex).max() ?? 0) + 1
            slide.design.elements.append(duplicate)
            self.selectedElementID = duplicate.id
        }
    }

    func bringSelectedElementForward() {
        updateSelectedElement { element in
            element.zIndex += 1
        }
    }

    func sendSelectedElementBackward() {
        updateSelectedElement { element in
            element.zIndex -= 1
        }
    }

    func nudgeSelectedElement(dx: Double, dy: Double) {
        updateSelectedElement { element in
            guard !element.locked else {
                return
            }
            element.frame = element.frame.offsetBy(dx: dx, dy: dy)
        }
    }

    func selectElement(_ elementID: String?) {
        selectedElementID = elementID
    }

    private func load(project: PandaProject, fileURL: URL?) {
        self.project = ProjectNormalizer.normalized(project)
        currentFileURL = fileURL
        hasUnsavedChanges = false
        undoStore.reset()
        outputMode = .live
        selectFirstSlide()
        queuedSlideID = selectedSlideID
        liveSlideID = selectedSlideID
        selectedElementID = selectedSlide?.design.elements.first(where: { $0.text != nil })?.id
        isStartPanelPresented = false
    }

    private func editProject(_ edit: (inout PandaProject) -> Void) {
        undoStore.register(project)
        edit(&project)
        project = ProjectNormalizer.normalized(project)
        repairSelection()
        hasUnsavedChanges = true
    }

    private func selectFirstSlide() {
        let first = flattenedSlides.first
        selectedServiceItemID = first?.serviceItemID
        selectedSlideID = first?.slide.id
        selectedElementID = first?.slide.design.elements.first(where: { $0.text != nil })?.id
    }

    private func repairSelection() {
        let validSlideIDs = Set(flattenedSlides.map { $0.slide.id })
        if let selectedSlideID, !validSlideIDs.contains(selectedSlideID) {
            self.selectedSlideID = flattenedSlides.first?.slide.id
        }
        if let queuedSlideID, !validSlideIDs.contains(queuedSlideID) {
            self.queuedSlideID = selectedSlideID
        }
        if let liveSlideID, !validSlideIDs.contains(liveSlideID) {
            self.liveSlideID = selectedSlideID
        }
        if let selectedSlide = selectedSlide {
            let validElementIDs = Set(selectedSlide.design.elements.map(\.id))
            if let selectedElementID, !validElementIDs.contains(selectedElementID) {
                self.selectedElementID = selectedSlide.design.elements.first?.id
            }
        }
        selectedServiceItemID = flattenedSlides.first(where: { $0.slide.id == selectedSlideID })?.serviceItemID
    }

    private func slide(withID id: String?) -> Slide? {
        guard let id else {
            return nil
        }
        return flattenedSlides.first(where: { $0.slide.id == id })?.slide
    }

    private func neighborSlide(from slideID: String?, offset: Int) -> Slide? {
        guard let slideID,
              let currentIndex = flattenedSlides.firstIndex(where: { $0.slide.id == slideID }) else {
            return nil
        }
        return flattenedSlides[safe: currentIndex + offset]?.slide
    }

    private func reindexSlides(in item: inout ServiceItem) {
        for index in item.slides.indices {
            item.slides[index].orderIndex = index
        }
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        guard indices.contains(index) else {
            return nil
        }
        return self[index]
    }
}
