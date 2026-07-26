# Load-bearing flows

## Save a reflection

- Actor: local app user
- Precondition: all cards in the current spread are revealed
- Success: a `ReflectionEntry` containing card orientations, mood, interpretation, and notes is persisted

1. `DrawView` creates unique `DrawnCard` values.
2. `RitualCardView` permits a reveal only when all earlier cards are revealed.
3. `OracleReadingView` requests an interpretation through `OracleInterpreting`.
4. The user adds optional notes and selects Save.
5. `ModelContext.save()` writes the entry; failure rolls back and leaves the reading visible for retry.

No authorization boundary exists because there are no accounts. The integrity boundary is the local SwiftData save.

## Export reflections

- Actor: local app user
- Precondition: at least one matching reflection exists
- Success: a paginated PDF is written to a user-selected Files destination

1. `BookView` passes filtered entries to `ReflectionPDFBuilder`.
2. TextKit lays content into page-sized text containers.
3. `fileExporter` presents the system destination picker.
4. Export failure is shown without deleting or modifying source entries.

Trust-boundary crossing: local private journal content leaves the app container only after the user chooses an export destination.

## AR card placement

- Actor: local app user
- Precondition: camera permission and supported AR world tracking
- Success: one or three card entities are placed on a detected surface

1. iPadOS requests camera permission using the `Info.plist` usage description.
2. ARKit detects surfaces; RealityKit creates anchors and card entities.
3. Local bundled images become unlit textures.
4. Taps reveal cards in order; gestures move, rotate, and scale entities.

Camera frames are consumed by Apple frameworks and are not sent to Arcana services.

## Optional remote Oracle

This flow is disabled unless `ORACLE_API_BASE_URL` is configured. If enabled, it sends reading context over HTTPS to `/v1/oracle/readings`. Production enablement requires a documented server owner, authentication method, retention policy, rate limits, and user-facing consent.

