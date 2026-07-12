import AppKit
import Foundation

// Rundown, slide, and layer editing. Every mutation funnels through
// `editProject`, which snapshots undo state (coalescing continuous edits
// like typing and dragging into single steps) and repairs selection.
extension WorkspaceStore {
    /// Applies `edit` to the project.
    ///
    /// - Parameters:
    ///   - token: coalescing key for continuous edits; consecutive edits with
    ///     the same token merge into one undo step.
    ///   - structural: pass `true` when sections/slides/elements are added,
    ///     removed, or reordered so order indexes and z-indexes are repaired.
    func editProject(token: String? = nil, structural: Bool = false, _ edit: (inout PandaProject) -> Void) {
        undoStore.register(project, token: token)
        edit(&project)
        if structural {
            project = ProjectNormalizer.normalized(project)
        }
        rebuildFlattenedSlides()
        repairSelection()
        hasUnsavedChanges = true
    }

    /// Ends a continuous edit (drag, resize, typing burst) so the next edit
    /// starts a fresh undo step.
    func endContinuousEdit() {
        undoStore.breakCoalescing()
    }

    func undo() {
        guard let previous = undoStore.undo(current: project) else {
            return
        }
        project = previous
        rebuildFlattenedSlides()
        repairSelection()
        hasUnsavedChanges = true
    }

    func redo() {
        guard let next = undoStore.redo(current: project) else {
            return
        }
        project = next
        rebuildFlattenedSlides()
        repairSelection()
        hasUnsavedChanges = true
    }

    // MARK: - Project

    func updateProjectName(_ name: String) {
        editProject(token: "project-name") { project in
            project.name = name
        }
    }

    // MARK: - Sections

    func addServiceItem(type: ServiceItemType = .custom) {
        editProject(structural: true) { project in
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

    func renameServiceItem(_ serviceItemID: String, title: String) {
        editProject(token: "section-title-\(serviceItemID)") { project in
            guard let index = project.serviceItems.firstIndex(where: { $0.id == serviceItemID }) else {
                return
            }
            project.serviceItems[index].title = title
        }
    }

    func duplicateServiceItem(_ serviceItemID: String) {
        editProject(structural: true) { project in
            guard let index = project.serviceItems.firstIndex(where: { $0.id == serviceItemID }) else {
                return
            }
            var copy = project.serviceItems[index]
            copy.id = UUID().uuidString
            copy.title += " Copy"
            copy.slides = copy.slides.map { slide in
                var freshSlide = slide
                freshSlide.id = UUID().uuidString
                freshSlide.design.elements = freshSlide.design.elements.map { element in
                    var freshElement = element
                    freshElement.id = UUID().uuidString
                    return freshElement
                }
                return freshSlide
            }
            project.serviceItems.insert(copy, at: index + 1)
            selectedServiceItemID = copy.id
            selectedSlideID = copy.slides.first?.id
            queuedSlideID = selectedSlideID
        }
    }

    func deleteServiceItem(_ serviceItemID: String) {
        editProject(structural: true) { project in
            project.serviceItems.removeAll { $0.id == serviceItemID }
        }
        if selectedSlideID == nil {
            selectFirstSlide()
        }
    }

    func moveServiceItem(_ serviceItemID: String, delta: Int) {
        guard let currentIndex = project.serviceItems.firstIndex(where: { $0.id == serviceItemID }) else {
            return
        }
        let targetIndex = currentIndex + delta
        guard project.serviceItems.indices.contains(targetIndex) else {
            return
        }

        editProject(structural: true) { project in
            project.serviceItems.swapAt(currentIndex, targetIndex)
        }
    }

    func importSong(title: String, lyrics: String) {
        let trimmedLyrics = lyrics.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedLyrics.isEmpty else {
            return
        }

        editProject(structural: true) { project in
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

    // MARK: - Slides

    func addSlide(toSection serviceItemID: String? = nil) {
        let itemID = serviceItemID ?? selectedServiceItemID ?? project.serviceItems.first?.id
        guard let itemID,
              let item = project.serviceItems.first(where: { $0.id == itemID }) else {
            addServiceItem()
            return
        }

        editProject(structural: true) { project in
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

    func duplicateSlide(_ slideID: String? = nil) {
        guard let slideID = slideID ?? selectedSlideID else {
            return
        }

        editProject(structural: true) { project in
            guard let (itemIndex, slideIndex) = project.indexPath(ofSlide: slideID) else {
                return
            }
            var duplicate = project.serviceItems[itemIndex].slides[slideIndex]
            duplicate.id = UUID().uuidString
            duplicate.title += " Copy"
            duplicate.design.elements = duplicate.design.elements.map { element in
                var copy = element
                copy.id = UUID().uuidString
                return copy
            }
            project.serviceItems[itemIndex].slides.insert(duplicate, at: slideIndex + 1)
            selectedSlideID = duplicate.id
            queuedSlideID = duplicate.id
        }
    }

    func deleteSlide(_ slideID: String? = nil) {
        guard let slideID = slideID ?? selectedSlideID else {
            return
        }

        let wasLive = liveSlideID == slideID
        let neighbor = flattenedSlides.firstIndex { $0.slide.id == slideID }

        editProject(structural: true) { project in
            guard let (itemIndex, slideIndex) = project.indexPath(ofSlide: slideID) else {
                return
            }
            project.serviceItems[itemIndex].slides.remove(at: slideIndex)
        }

        if let neighbor {
            let replacement = flattenedSlides[safe: min(neighbor, flattenedSlides.count - 1)]?.slide.id
            selectedSlideID = replacement
            queuedSlideID = replacement
            if wasLive {
                liveSlideID = replacement
            }
            repairSelection()
        }
    }

    func moveSlide(_ slideID: String? = nil, delta: Int) {
        guard let slideID = slideID ?? selectedSlideID,
              let (itemIndex, slideIndex) = project.indexPath(ofSlide: slideID) else {
            return
        }

        let targetIndex = slideIndex + delta
        guard project.serviceItems[itemIndex].slides.indices.contains(targetIndex) else {
            return
        }

        editProject(structural: true) { project in
            project.serviceItems[itemIndex].slides.swapAt(slideIndex, targetIndex)
        }
    }

    /// Reorders slides within a section (sidebar drag and drop).
    func moveSlides(inSection serviceItemID: String, fromOffsets: IndexSet, toOffset: Int) {
        guard let itemIndex = project.serviceItems.firstIndex(where: { $0.id == serviceItemID }) else {
            return
        }

        editProject(structural: true) { project in
            project.serviceItems[itemIndex].slides.move(fromOffsets: fromOffsets, toOffset: toOffset)
        }
    }

    func updateSelectedSlide(token: String? = nil, _ update: (inout Slide) -> Void) {
        updateSlide(selectedSlideID, token: token, update)
    }

    func updateSlide(_ slideID: String?, token: String? = nil, _ update: (inout Slide) -> Void) {
        guard let slideID, let (itemIndex, slideIndex) = project.indexPath(ofSlide: slideID) else {
            return
        }

        editProject(token: token) { project in
            update(&project.serviceItems[itemIndex].slides[slideIndex])
            project.serviceItems[itemIndex].slides[slideIndex].body =
                ProjectNormalizer.compatibilityBody(for: project.serviceItems[itemIndex].slides[slideIndex])
        }
    }

    /// Renames a slide. If a text element still shows the old title verbatim
    /// (the template default), it is renamed in sync; customized canvas text
    /// is left alone.
    func renameSelectedSlide(_ title: String) {
        guard let slide = selectedSlide else {
            return
        }
        let oldTitle = slide.title
        updateSelectedSlide(token: "slide-title-\(slide.id)") { slide in
            slide.title = title
            if let index = slide.design.elements.firstIndex(where: {
                $0.text?.text == oldTitle && $0.name.localizedCaseInsensitiveContains("title")
            }) {
                slide.design.elements[index].text?.text = title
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
            selectedElementID = slide.design.primaryTextElement?.id
        }
    }

    // MARK: - Layers

    func addTextLayer(kind: SlideElementKind = .text) {
        updateSelectedSlide { slide in
            let label: String
            let defaultText: String
            var properties: TextElementProperties
            switch kind {
            case .scriptureText:
                label = "Scripture"
                defaultText = "Scripture text"
                properties = .lyric(defaultText)
                properties.fontSize = 56
                properties.alignment = .left
            case .songLyricText:
                label = "Lyric"
                defaultText = "Lyric text"
                properties = .lyric(defaultText)
            default:
                label = "Text"
                defaultText = "New text"
                properties = .lyric(defaultText)
                properties.fontSize = 64
            }

            let element = SlideElement(
                name: label,
                kind: kind,
                frame: CanvasFrame(x: 360, y: 370, width: 1200, height: 240),
                zIndex: nextZIndex(in: slide),
                text: properties
            )
            slide.design.elements.append(element)
            selectedElementID = element.id
        }
    }

    func addShapeLayer() {
        updateSelectedSlide { slide in
            let element = SlideElement(
                name: "Shape",
                kind: .shape,
                frame: CanvasFrame(x: 420, y: 420, width: 1080, height: 190),
                opacity: 0.55,
                zIndex: nextZIndex(in: slide),
                shape: ShapeProperties(
                    kind: .rectangle,
                    fill: RGBAColor(red: 0, green: 0, blue: 0, alpha: 0.45),
                    cornerRadius: 16
                )
            )
            slide.design.elements.append(element)
            selectedElementID = element.id
        }
    }

    func addLowerThirdLayer() {
        updateSelectedSlide { slide in
            let element = SlideElement(
                name: "Lower Third",
                kind: .lowerThird,
                frame: CanvasFrame(x: 120, y: 820, width: 1100, height: 150),
                zIndex: nextZIndex(in: slide),
                lowerThird: LowerThirdProperties(
                    title: "Name",
                    subtitle: "Role or reference",
                    fill: RGBAColor(red: 0, green: 0, blue: 0, alpha: 0.72),
                    accent: .amber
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
                let element = SlideElement(
                    name: media.name,
                    kind: .image,
                    frame: CanvasFrame(x: 360, y: 220, width: 1200, height: 675),
                    zIndex: nextZIndex(in: slide),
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

    func updateSelectedElement(token: String? = nil, _ update: (inout SlideElement) -> Void) {
        updateElement(selectedElementID, token: token, update)
    }

    func updateElement(_ elementID: String?, token: String? = nil, _ update: (inout SlideElement) -> Void) {
        guard let elementID else {
            return
        }

        updateSelectedSlide(token: token) { slide in
            guard let index = slide.design.elements.firstIndex(where: { $0.id == elementID }) else {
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
            slide.design.elements = ProjectNormalizer.compactedZIndexes(slide.design.elements)
            self.selectedElementID = slide.design.orderedElements.last?.id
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
            duplicate.zIndex = nextZIndex(in: slide)
            slide.design.elements.append(duplicate)
            self.selectedElementID = duplicate.id
        }
    }

    /// Swaps the selected element with its neighbor in paint order.
    func moveSelectedElement(forward: Bool) {
        guard let selectedElementID, let slide = selectedSlide else {
            return
        }

        let ordered = ProjectNormalizer.compactedZIndexes(slide.design.elements)
            .sorted { $0.zIndex < $1.zIndex }
        guard let position = ordered.firstIndex(where: { $0.id == selectedElementID }) else {
            return
        }
        let neighborPosition = position + (forward ? 1 : -1)
        guard ordered.indices.contains(neighborPosition) else {
            return
        }
        let neighborID = ordered[neighborPosition].id

        updateSelectedSlide { slide in
            slide.design.elements = ProjectNormalizer.compactedZIndexes(slide.design.elements)
            guard let selectedIndex = slide.design.elements.firstIndex(where: { $0.id == selectedElementID }),
                  let neighborIndex = slide.design.elements.firstIndex(where: { $0.id == neighborID }) else {
                return
            }
            let z = slide.design.elements[selectedIndex].zIndex
            slide.design.elements[selectedIndex].zIndex = slide.design.elements[neighborIndex].zIndex
            slide.design.elements[neighborIndex].zIndex = z
        }
    }

    func nudgeSelectedElement(dx: Double, dy: Double) {
        guard let element = selectedElement, !element.locked else {
            return
        }
        updateElement(element.id, token: "element-frame-\(element.id)") { element in
            element.frame = element.frame.offsetBy(dx: dx, dy: dy)
        }
    }

    private func nextZIndex(in slide: Slide) -> Int {
        (slide.design.elements.map(\.zIndex).max() ?? -1) + 1
    }
}

private extension PandaProject {
    func indexPath(ofSlide slideID: String) -> (itemIndex: Int, slideIndex: Int)? {
        for itemIndex in serviceItems.indices {
            if let slideIndex = serviceItems[itemIndex].slides.firstIndex(where: { $0.id == slideID }) {
                return (itemIndex, slideIndex)
            }
        }
        return nil
    }
}
