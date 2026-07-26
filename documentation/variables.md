# Variables and secrets

| Name | Used by | Scope | Source | Rotation | Risk |
|---|---|---|---|---|---|
| `ORACLE_API_BASE_URL` | `RemoteOracleService` | Client configuration | Optional Info.plist/build setting | Change with release configuration | Enables outbound reflection context; must be HTTPS and documented |
| `teamIdentifier` | App signing | Developer machine/project | `Package.swift` | Replace when signing owner changes | Not a secret, but tied to a developer team |
| `bundleIdentifier` | App identity | App target | `Package.swift` | Change only with product identity plan | Changing after release creates a different app identity |

No API key, password, bearer token, private key, analytics key, or service credential is bundled. A future remote Oracle must not place a provider secret in the iPad client; the app should call a controlled backend instead.

## Before public release

- Confirm no secrets are present in source or Git history.
- Keep `.env` files ignored.
- Confirm the Oracle endpoint is absent or points to an owned HTTPS backend.
- Replace signing configuration as required by the publishing account.
- Review App Privacy declarations whenever network or analytics behavior changes.

