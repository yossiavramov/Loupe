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
    @State private var library: LibraryModel
    @Environment(\.scenePhase) private var scenePhase

    /// Saved decisions, review progress and the library bookmark, on this
    /// device only.
    private let reviewData: ModelContainer

    init() {
        do {
            reviewData = try ReviewStore.makeContainer()
        } catch {
            fatalError("Couldn't open the saved review data: \(error)")
        }
        let catchUp = LibraryCatchUp(
            history: SystemLibraryHistory(),
            store: ReviewStore(modelContainer: reviewData)
        )
        _library = State(initialValue: LibraryModel(catchUp: catchUp))
    }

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
