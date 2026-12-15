//
//  LoupeApp.swift
//  Loupe
//
//  Created by Yossi Avramov on 08/12/2026.
//

import SwiftUI

@main
struct LoupeApp: App {
    @State private var photoAccess = PhotoAccessModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(photoAccess)
        }
        .onChange(of: scenePhase) {
            // Picks up a change made in the Settings app.
            if scenePhase == .active { photoAccess.refresh() }
        }
    }
}
