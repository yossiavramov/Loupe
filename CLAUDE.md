# Loupe

A native iPadOS/iOS SwiftUI app for manually culling a photo library
(keep / delete / undecided). Nothing is deleted without explicit confirmation.

## Project rules
- iOS/iPadOS 27.2+, iPhone and iPad only. Swift 6, strict concurrency complete.
- Apple frameworks only. No third-party or SwiftPM dependencies.
- All UI text goes through `Loupe/Localizable.xcstrings`. Layouts must work right-to-left (Hebrew comes later).
- Fragile project changes (targets, signing, capabilities, package links) are done in the Xcode GUI, not by editing `Loupe.xcodeproj` by hand.

## Layout
One app target, no local packages (the app is small).
- `Loupe/App/`: app entry point and root view.
- `Loupe/Core/`: data model, PhotoKit layer, review logic. Foundation, PhotoKit and SwiftData only, never SwiftUI or UIKit. Mark types `nonisolated` (the target defaults to MainActor isolation).
- `Loupe/Components/`: reusable SwiftUI views (add when the first one exists).
- `Loupe/Features/`: screens, one folder per screen or mode. The selected `ReviewMode` is the home screen (`ModeHomeView`); pushed screens go through `Route` in `App/RootView.swift`.
- `Loupe/Features/Developer/`: hidden Developer screen (long press the Version row in Settings).
  - Feature flags: `Loupe/App/FeatureFlags.swift` (`@Observable`, saved in `UserDefaults`). Add a property plus one line in `FeatureFlags.toggles`.
  - Test screens: add one line to `DeveloperTestScreen.all` in `DeveloperTestScreens.swift`.
- `LoupeTests/`: Swift Testing tests.

## Build and test
```
xcodebuild -scheme Loupe -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2' test
```
