import SwiftUI

struct PreferencesView: View {
    @EnvironmentObject private var store: WorkspaceStore
    @AppStorage("appAppearance") private var appAppearanceRaw = AppAppearance.system.rawValue

    var body: some View {
        Form {
            Section {
                Picker("Appearance", selection: Binding(
                    get: { AppAppearance(rawValue: appAppearanceRaw) ?? .system },
                    set: { appAppearanceRaw = $0.rawValue }
                )) {
                    ForEach(AppAppearance.allCases) { appearance in
                        Text(appearance.title).tag(appearance)
                    }
                }
                .pickerStyle(.segmented)
            } footer: {
                Text("App and stage monitor chrome follow this setting. Slide output always keeps the slide design colors.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Section {
                LabeledContent("Recent projects") {
                    Button("Clear List") {
                        store.clearRecentProjects()
                    }
                    .disabled(store.recentProjects.isEmpty)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize()
    }
}
