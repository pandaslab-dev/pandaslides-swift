import AppKit
import Foundation
import SwiftUI

/// Central state for the operator workspace: the loaded project, the
/// selection/queue/live pointers, and the output mode.
///
/// Project mutations flow through `editProject` (see WorkspaceStore+Editing)
/// so every change registers undo, repairs selection, and marks the project
/// dirty. File lifecycle lives in WorkspaceStore+Files.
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
    @Published private(set) var flattenedSlides: [FlattenedSlide] = []
    @Published var isStartPanelPresented = false
    @Published var isSongImportPresented = false
    @Published var errorMessage: String?
    @Published var pendingAction: ProjectAction?

    let undoStore = UndoRedoStore()

    init(project: PandaProject = ProjectTemplates.newBlankProject(), showStartPanel: Bool = false) {
        self.project = ProjectNormalizer.normalized(project)
        recentProjects = RecentProjectsStore.load()
        isStartPanelPresented = showStartPanel
        rebuildFlattenedSlides()
        selectFirstSlide()
        queuedSlideID = selectedSlideID
        liveSlideID = selectedSlideID
    }

    // MARK: - Derived state

    var selectedSlide: Slide? { slide(withID: selectedSlideID) }
    var queuedSlide: Slide? { slide(withID: queuedSlideID) }
    var liveSlide: Slide? { slide(withID: liveSlideID) }

    /// The slide after the live slide, shown as "next" on the stage monitor.
    var nextSlide: Slide? {
        guard let liveSlideID,
              let currentIndex = flattenedSlides.firstIndex(where: { $0.slide.id == liveSlideID }) else {
            return flattenedSlides.first?.slide
        }
        return flattenedSlides[safe: currentIndex + 1]?.slide
    }

    var selectedElement: SlideElement? {
        guard let slide = selectedSlide, let selectedElementID else {
            return nil
        }
        return slide.design.elements.first { $0.id == selectedElementID }
    }

    var canUndo: Bool { undoStore.canUndo }
    var canRedo: Bool { undoStore.canRedo }

    func slide(withID id: String?) -> Slide? {
        guard let id else {
            return nil
        }
        return flattenedSlides.first { $0.slide.id == id }?.slide
    }

    // MARK: - Selection

    func selectSlide(_ slideID: String, queue: Bool = true) {
        selectedSlideID = slideID
        selectedServiceItemID = flattenedSlides.first { $0.slide.id == slideID }?.serviceItemID
        selectedElementID = slide(withID: slideID)?.design.primaryTextElement?.id
        if queue {
            queuedSlideID = slideID
        }
        undoStore.breakCoalescing()
    }

    func selectServiceItem(_ serviceItemID: String) {
        selectedServiceItemID = serviceItemID
        if let first = flattenedSlides.first(where: { $0.serviceItemID == serviceItemID }) {
            selectSlide(first.slide.id)
        }
    }

    func selectElement(_ elementID: String?) {
        selectedElementID = elementID
        undoStore.breakCoalescing()
    }

    // MARK: - Transport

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
        stepLive(offset: 1)
    }

    func previousLive() {
        stepLive(offset: -1)
    }

    func queueNext() {
        stepQueue(offset: 1)
    }

    func queuePrevious() {
        stepQueue(offset: -1)
    }

    func toggleBlackout() {
        outputMode = outputMode == .blackout ? .live : .blackout
    }

    func toggleLogo() {
        outputMode = outputMode == .logo ? .live : .logo
    }

    private func stepLive(offset: Int) {
        guard let target = neighborSlide(from: liveSlideID ?? selectedSlideID, offset: offset)
            ?? flattenedSlides.first?.slide else {
            return
        }
        selectSlide(target.id)
        liveSlideID = target.id
        outputMode = .live
    }

    private func stepQueue(offset: Int) {
        let anchor = queuedSlideID ?? liveSlideID ?? selectedSlideID
        guard let target = neighborSlide(from: anchor, offset: offset) else {
            return
        }
        selectSlide(target.id)
    }

    private func neighborSlide(from slideID: String?, offset: Int) -> Slide? {
        guard let slideID,
              let currentIndex = flattenedSlides.firstIndex(where: { $0.slide.id == slideID }) else {
            return nil
        }
        return flattenedSlides[safe: currentIndex + offset]?.slide
    }

    // MARK: - Internal state maintenance

    func rebuildFlattenedSlides() {
        var index = 0
        var slides: [FlattenedSlide] = []
        for item in project.serviceItems {
            for slide in item.slides {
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
        flattenedSlides = slides
    }

    func selectFirstSlide() {
        let first = flattenedSlides.first
        selectedServiceItemID = first?.serviceItemID
        selectedSlideID = first?.slide.id
        selectedElementID = first?.slide.design.primaryTextElement?.id
    }

    /// Points selection, queue, and live at valid slides after a mutation.
    func repairSelection() {
        let validSlideIDs = Set(flattenedSlides.map(\.slide.id))
        if let selectedSlideID, !validSlideIDs.contains(selectedSlideID) {
            self.selectedSlideID = flattenedSlides.first?.slide.id
        }
        if let queuedSlideID, !validSlideIDs.contains(queuedSlideID) {
            self.queuedSlideID = selectedSlideID
        }
        if let liveSlideID, !validSlideIDs.contains(liveSlideID) {
            self.liveSlideID = selectedSlideID
        }
        if let selectedSlide {
            let validElementIDs = Set(selectedSlide.design.elements.map(\.id))
            if let selectedElementID, !validElementIDs.contains(selectedElementID) {
                self.selectedElementID = selectedSlide.design.primaryTextElement?.id
            }
        } else {
            selectedElementID = nil
        }
        selectedServiceItemID = flattenedSlides.first { $0.slide.id == selectedSlideID }?.serviceItemID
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
