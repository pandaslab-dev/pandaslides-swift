import AppKit
import Foundation

/// A project-replacing action that may need an unsaved-changes confirmation
/// before it runs.
enum ProjectAction: Identifiable, Equatable {
    case newBlank
    case newSundayService
    case openDemo
    case openPanel
    case open(URL)

    var id: String {
        switch self {
        case .newBlank: "newBlank"
        case .newSundayService: "newSundayService"
        case .openDemo: "openDemo"
        case .openPanel: "openPanel"
        case .open(let url): "open-\(url.path)"
        }
    }
}

// Project lifecycle: creating, opening, saving, and recent projects.
extension WorkspaceStore {
    /// Runs `action`, first asking about unsaved changes if there are any.
    func request(_ action: ProjectAction) {
        if hasUnsavedChanges {
            pendingAction = action
        } else {
            perform(action)
        }
    }

    func perform(_ action: ProjectAction) {
        switch action {
        case .newBlank:
            load(project: ProjectTemplates.newBlankProject(), fileURL: nil)
        case .newSundayService:
            load(project: ProjectTemplates.newSundayServiceProject(), fileURL: nil)
        case .openDemo:
            load(project: ProjectTemplates.demoProject(), fileURL: nil)
        case .openPanel:
            openProjectWithPanel()
        case .open(let url):
            openProject(from: url)
        }
    }

    func confirmPendingActionSaving() {
        guard let action = pendingAction else {
            return
        }
        pendingAction = nil
        if saveProject() {
            perform(action)
        }
    }

    func confirmPendingActionDiscarding() {
        guard let action = pendingAction else {
            return
        }
        pendingAction = nil
        hasUnsavedChanges = false
        perform(action)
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

    /// Saves to the current file, or runs Save As for unsaved projects.
    /// Returns `false` when the user cancels or the write fails.
    @discardableResult
    func saveProject() -> Bool {
        guard let currentFileURL else {
            return saveProjectAs()
        }

        do {
            try ProjectFileService.save(project, to: currentFileURL)
            project = ProjectNormalizer.normalizedForSave(project)
            rebuildFlattenedSlides()
            hasUnsavedChanges = false
            recentProjects = RecentProjectsStore.add(url: currentFileURL, projectName: project.name)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    @discardableResult
    func saveProjectAs() -> Bool {
        let defaultName = project.name.isEmpty ? "PandaSlides" : project.name
        let panel = NSSavePanel.pandaProjectSavePanel(defaultName: defaultName)
        guard panel.runModal() == .OK, let url = panel.url else {
            return false
        }
        currentFileURL = url
        return saveProject()
    }

    func removeRecentProject(_ recent: RecentProject) {
        recentProjects = RecentProjectsStore.remove(path: recent.path)
    }

    func clearRecentProjects() {
        RecentProjectsStore.clear()
        recentProjects = []
    }

    private func load(project: PandaProject, fileURL: URL?) {
        self.project = ProjectNormalizer.normalized(project)
        currentFileURL = fileURL
        hasUnsavedChanges = false
        undoStore.reset()
        outputMode = .live
        rebuildFlattenedSlides()
        selectFirstSlide()
        queuedSlideID = selectedSlideID
        liveSlideID = selectedSlideID
        isStartPanelPresented = false
    }
}
