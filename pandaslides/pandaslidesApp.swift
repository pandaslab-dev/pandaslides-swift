//
//  pandaslidesApp.swift
//  pandaslides
//
//  Created by panda on 7/3/26.
//

import SwiftUI

@main
struct PandaSlidesApp: App {
    @StateObject private var store = WorkspaceStore()
    @StateObject private var windows = WindowCoordinator()
    @AppStorage("appAppearance") private var appAppearanceRaw = AppAppearance.system.rawValue

    var body: some Scene {
        WindowGroup {
            OperatorView()
                .environmentObject(store)
                .environmentObject(windows)
                .preferredColorScheme(appearance.colorScheme)
                .frame(minWidth: 1180, minHeight: 760)
                .onAppear {
                    windows.updateAppearance(appearance)
                }
                .onChange(of: appAppearanceRaw) { _, newValue in
                    windows.updateAppearance(AppAppearance(rawValue: newValue) ?? .system)
                }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1480, height: 900)
        .commands {
            PandaCommands(store: store, windows: windows)
        }

        Settings {
            PreferencesView()
                .preferredColorScheme(appearance.colorScheme)
                .onAppear {
                    windows.updateAppearance(appearance)
                }
                .onChange(of: appAppearanceRaw) { _, newValue in
                    windows.updateAppearance(AppAppearance(rawValue: newValue) ?? .system)
                }
        }
    }

    private var appearance: AppAppearance {
        AppAppearance(rawValue: appAppearanceRaw) ?? .system
    }
}
