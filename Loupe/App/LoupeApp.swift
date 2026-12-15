//
//  LoupeApp.swift
//  Loupe
//
//  Created by Yossi Avramov on 08/12/2026.
//

import SwiftUI

@main
struct LoupeApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(FeatureFlags.shared)
                .requestPhotoAccessOnLaunch() // Temporary, see PhotoAccessRequest.swift
        }
    }
}
