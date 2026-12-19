//
//  LoupeApp.swift
//  Loupe
//
//  Created by Yossi Avramov on 08/12/2026.
//

import SwiftData
import SwiftUI

@main
struct LoupeApp: App {
    @State private var photoAccess = PhotoAccessModel()
    @State private var library = LibraryModel()
    @Environment(\.scenePhase) private var scenePhase

    /// Saved decisions and review progress, on this device only.
    private let reviewData: ModelContainer = {
        do {
            return try ReviewStore.makeContainer()
        } catch {
            fatalError("Couldn't open the saved review data: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(photoAccess)
                .environment(library)
                .modelContainer(reviewData)
        }
        .onChange(of: scenePhase) {
            // Picks up a change made in the Settings app.
            if scenePhase == .active { photoAccess.refresh() }
        }
    }
}
