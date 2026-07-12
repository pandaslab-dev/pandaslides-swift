import Foundation

struct RecentProject: Codable, Identifiable, Equatable {
    var id: String { path }
    var name: String
    var path: String
    var lastOpened: Date

    var url: URL {
        URL(fileURLWithPath: path)
    }
}

enum RecentProjectsStore {
    private static let key = "PandaSlidesRecentProjects"
    private static let limit = 10

    static func load() -> [RecentProject] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let items = try? JSONDecoder().decode([RecentProject].self, from: data) else {
            return []
        }

        return items.sorted { $0.lastOpened > $1.lastOpened }
    }

    static func add(url: URL, projectName: String) -> [RecentProject] {
        var items = load().filter { $0.path != url.path }
        items.insert(
            RecentProject(name: projectName, path: url.path, lastOpened: Date()),
            at: 0
        )
        items = Array(items.prefix(limit))
        save(items)
        return items
    }

    static func remove(path: String) -> [RecentProject] {
        let items = load().filter { $0.path != path }
        save(items)
        return items
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }

    private static func save(_ items: [RecentProject]) {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
