//
//  ContentView.swift
//  pandaslides
//
//  Created by panda on 7/3/26.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        OperatorView()
    }
}

#Preview {
    ContentView()
        .environmentObject(WorkspaceStore())
        .environmentObject(WindowCoordinator())
}
