# Arcana

![Arcana app icon](Assets.xcassets/AppIcon.appiconset/AppIcon.png)

Arcana is an iPad-only tarot reflection app built with Swift 6, SwiftUI, SwiftData, ARKit, RealityKit, and AVFoundation. It uses tarot as a prompt for self-reflection and does not claim to predict the future.

## Features

- Daily mood check-in and a stable daily card
- One Card, Three Cards, and Celtic Cross readings
- Sequential card reveals with upright and reversed meanings
- A searchable 78-card constellation with discovery and favorites
- Local reflection journal with editable notes and multi-page PDF export
- One-card and three-card AR layouts with real card artwork
- A three-track ambient playlist and generated interaction effects
- Local-first profile and settings; no account required

## Requirements

- Xcode with Swift 6 support
- iOS/iPadOS 17 or later
- iPad simulator for the standard experience
- A physical iPad for camera tracking, surface detection, and final AR validation

## Run locally

1. Open `Package.swift` in Xcode.
2. Select the `Arcana` scheme and an iPad destination.
3. For a physical device, replace `teamIdentifier` and, if necessary, `bundleIdentifier` in `Package.swift` with your own signing configuration.
4. Build and run.

Release simulator build:

```sh
xcodebuild \
  -scheme Arcana \
  -configuration Release \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  build
```

## Architecture

Arcana uses SwiftUI's data-driven Model-View style with feature folders, a small shared UI layer, an `ArcanaCore` domain module, and focused services:

- `App/MyApp.swift` creates the SwiftData container and app root.
- `App/ContentView.swift` owns app navigation and shared environment objects.
- `Features/` groups views by user-facing area: Home, Draw, Book, Profile, and Settings.
- `Shared/ArcanaUI.swift` contains the visual theme and reusable card/button components.
- `Sources/ArcanaCore/TarotDeck.swift` owns the tarot domain models, image mapping, daily-card rules, and SwiftData models.
- `Features/Draw/ARTarotView.swift` bridges SwiftUI to RealityKit through `UIViewRepresentable` and a coordinator.
- `Services/SoundscapeManager.swift` owns ambient playback and generated sound effects.
- `Sources/ArcanaCore/OracleService.swift` abstracts local and optional remote interpretations.
- `Features/Book/ReflectionPDF.swift` paginates and exports journal entries.

See [`documentation/architecture.md`](documentation/architecture.md) for the review map.

## Repository layout

```text
Arcana.swiftpm/
├── App/                       # App entry, navigation, and shared state
├── Features/                  # User-facing SwiftUI features
├── Shared/                    # Reusable visual components
├── Services/                  # Audio and other app-level services
├── Sources/ArcanaCore/        # Domain models and Oracle services
├── Tests/                     # ArcanaCore unit tests
├── CardImages/ and Audio/     # Bundled media; verify rights before publishing
└── documentation/             # Architecture, flows, permissions, and testing notes
```

## Privacy and permissions

- Reflection entries and mood check-ins are stored locally with SwiftData.
- Preferences, favorites, and discovery progress are stored in UserDefaults.
- Camera access is used only for AR card placement.
- The remote Oracle endpoint is not configured by default.
- No login, advertising SDK, tracking SDK, or cloud synchronization is included.

## Tests and validation

The package includes unit tests for the 78-card contract, unique IDs and image mappings, non-repeating draws, stable daily cards, orientation meanings, and local Oracle behavior. GitHub Actions performs a Release simulator build and runs the unit tests on an iPad simulator.

AR camera tracking, real speaker/headphone behavior, and final App Store presentation still require physical-device review.

## Assets and licensing

The code and bundled media do not share an implied license. Review [`ASSETS_LICENSE.md`](ASSETS_LICENSE.md) before redistributing the repository. No open-source license is granted by this repository unless a separate `LICENSE` file is added by the project owner.

## Known limitations

- AR has not been fully validated on every physical iPad model.
- The remote Oracle service is an optional interface and has no bundled production endpoint.
- Some card descriptions are generated from reusable content templates and need editorial review.
