# Test coverage map

## Existing coverage

| Use case | Rule | Expected behavior | Evidence | Status |
|---|---|---|---|---|
| Deck integrity | Complete deck | Exactly 78 unique card IDs and image names | `TarotDeckTests` | Existing unit test |
| Draw integrity | No duplicates | A ten-card sample contains ten unique cards | `TarotDeckTests` | Existing unit test |
| Daily ritual | Stable result | Same calendar date returns the same card and orientation | `TarotDeckTests` | Existing unit test |
| Orientation | Meaning consistency | Reversed draw selects reversed meaning | `TarotDeckTests` | Existing unit test |
| Oracle | Orientation-aware copy | Local interpretation includes the active reversed meaning | `TarotDeckTests` | Existing async unit test |
| Compilation | Release build | iOS Simulator Release build succeeds | `.github/workflows/ci.yml` | CI required |
| Test execution | Core behavior | All `ArcanaCoreTests` run on an iPad simulator | `.github/workflows/ci.yml` | CI required |

## Proposed tests

| Use case | Rule | Expected behavior | Type | Status |
|---|---|---|---|---|
| Sequential reveal | No skipped cards | Card N is disabled until all earlier cards are revealed | Automated UI/unit | Proposed |
| Persistence | Durable journal | Saved reflection survives relaunch | Automated integration | Proposed |
| Persistence failure | Honest fallback | User sees temporary-storage warning | Automated integration | Proposed |
| PDF | No truncation | Long reading and notes create multiple readable pages | Automated + manual rendering | Proposed |
| AR | Correct physical behavior | Textures, orientation, gestures, and tracking work on device | Guarded manual | Proposed |
| Accessibility | Usable without vision/motion | VoiceOver order and Reduce Motion behavior remain correct | Manual review | Proposed |

## Gaps

1. Physical-device AR has no automated coverage.
2. SwiftData migration and corrupted-store recovery are not exercised automatically.
3. PDF visual layout is compiled but not pixel- or text-extraction-verified in CI.
4. Audio interruption and route-change behavior remains a physical-device manual check.
