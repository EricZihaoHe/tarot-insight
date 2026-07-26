# Architecture

## Product and assumptions

Arcana is an iPad-only, local-first tarot reflection app. Readings are prompts for reflection, not predictions or professional advice. The app has no account system, server dependency, advertising, tracking, scheduled work, email, SEO surface, or embedded autonomous agent.

## Stack

| Area | Technology | Responsibility |
|---|---|---|
| UI | SwiftUI | Navigation, feature screens, animation, accessibility |
| Domain | Swift value types | Cards, orientations, moods, spreads, daily-card rules |
| Structured storage | SwiftData | Reflections and daily check-ins |
| Preferences | UserDefaults / AppStorage | Profile, favorites, discovery, audio settings |
| AR | ARKit + RealityKit | Plane tracking, card entities, gestures, textures |
| Audio | AVFoundation | Ambient playlist and generated effects |
| Export | UIKit + TextKit | Paginated reflection PDFs |
| Optional network | URLSession | Unconfigured remote Oracle adapter |

## Runtime composition

`App/MyApp.swift` creates a persistent `ModelContainer`. If persistent initialization fails, Arcana falls back to an in-memory container and warns the user that changes are temporary. `App/ContentView.swift` creates `ArcanaStore` and `SoundscapeManager` and injects them into the view hierarchy.

`DrawnCard` is the shared reading result. It binds a `TarotCard` to one stable orientation, so the card image, active meaning, journal entry, and AR representation cannot independently disagree.

## Source boundaries

- `App`: app entry, tabs, app-wide state, and environment injection.
- `Features/Home`: welcome journey and daily sanctuary.
- `Features/Draw`: spread selection, sequential reveal, and Oracle reading.
- `Features/Book`: reflection history, editing, charts, and PDF export entry point.
- `Features/Profile`: card constellation and seeker summary.
- `Features/Settings`: profile and sound preferences.
- `Shared`: visual theme, card artwork loading, and reusable SwiftUI styles.
- `Services`: app-level services such as audio playback and generated effects.
- `Sources/ArcanaCore`: platform-light domain models and Oracle services covered by unit tests.

The feature layer depends on `ArcanaCore`; `ArcanaCore` does not depend on app views. Shared app state stays small and is injected from the root rather than hidden behind additional service or repository layers.

## Trust boundaries

- Camera frames stay inside ARKit/RealityKit and are not uploaded by Arcana.
- Reflections and profile data are local by default.
- Enabling `RemoteOracleService` would cross the device-to-server boundary and send card, mood, and recent-reflection context. No endpoint or credential is bundled.
- PDF export moves selected local journal content to a user-chosen Files location.

## Known risks and assumptions

- Media redistribution rights must be confirmed before the repository is public (`Audio/`, `CardImages/`).
- The remote Oracle adapter needs explicit privacy, authentication, rate-limit, and retention design before production use.
- Physical-device AR and audio-route behavior require manual validation.
- Some tarot copy uses reusable templates and requires editorial review.

## Related documents

- [`flows.md`](flows.md)
- [`permissions.md`](permissions.md)
- [`variables.md`](variables.md)
- [`tests.md`](tests.md)
