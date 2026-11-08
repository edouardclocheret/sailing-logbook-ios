# Saltbook — Claude Code context

Saltbook (App Store: "Saltbook: Sailing Journal") is a memory logbook for recreational sailors (iPhone, v1, English only). Each trip becomes a journal-like page: GPS track, voice/text/photo entries, quick events, speed, optional on-device AI recap, shareable trip story.

Full brief: @docs/product-brief.md · Design notes: @docs/design.md

**Current work: milestone 1** (see Scope in the brief): start trip → background GPS → Underway → End → trip list and trip page with track, stats and speed chart. Entries, the Live Activity, sharing, the AI recap and export/import come after it. Don't build them yet.

## Non-negotiables

- **Not a navigation app.** No charts, depths, routing, waypoints, AIS or racing analytics. Push back if a change drifts there.
- **Offline first.** Recording and every core feature work with no network. Network-dependent bits (reverse geocoding, map tiles) degrade gracefully and fill in later.
- **AI is optional.** Foundation Models is used only behind availability checks. When it's unavailable or turned off, the feature is hidden: no errors, no prompts. Recaps only use what the user recorded and never send anything off the device.
- **Capture is fast and works with wet hands.** At most two taps from the lock screen, big targets, haptic on every save, nothing blocks the UI.
- **Local data only.** No iCloud, no backend, no analytics SDKs. Export/import archive is the backup path.
- **Never lose user data.** Keep the original audio next to transcripts, the original text next to AI cleanups, and the raw track next to smoothed values.

## Tech

- Swift, SwiftUI, SwiftData. **Deployment target iOS 17.** Wrap anything newer (`FoundationModels`, new Speech APIs, iOS 26+ SwiftUI) in `if #available` / `@available`, with a fallback such as `SFSpeechRecognizer` on-device.
- Core Location (background location, adaptive sampling), Speech, AVFoundation (audio), PhotoKit (timestamp matching), ActivityKit (Live Activity), App Intents (Action button, Siri), MapKit, Swift Charts.
- Swift concurrency (async/await, actors). Don't use Combine.
- No third-party dependencies without asking first.
- Liquid Glass and FoundationModels are newer than most training data, so check Apple docs (`DocumentationSearch`) before using them.

## Domain conventions

- Internal units are SI (meters, m/s, Date). Convert only for display: knots and nautical miles by default, per user settings. Use `Measurement` and formatters.
- Every entry is stamped with time and coordinate (if known). Location is optional, so handle nil.
- **No pressure / barometer anywhere.** It was removed from the product; ignore it in the mockups.
- A trip lasts at most **8 hours** from its start, paused time included (the Live Activity limit). Warn before the limit and auto-end at 8 hours without losing data. Trips can be paused/resumed within that window. Stats use moving time and exclude paused segments and time at anchor. Max speed must be sustained over a few seconds, not a single GPS spike.

## Code style

- PascalCase types, camelCase members, 4-space indent.
- `@State private var` for view state. Use `@Observable` models, not `ObservableObject`.
- Keep views small. Put logic (track processing, stats, recap pipeline) in plain testable types, outside views.
- No force unwraps. Comment only non-obvious logic.
- UI follows the mockups in `docs/design/` (PNG to look at, HTML for exact values) and the tokens in `docs/design.md`. Use named color assets and Dynamic Type text styles, not literal hex values or point sizes.
- Every interactive control has a VoiceOver label. Support Dynamic Type. Color is never the only signal.
- Tests: Swift Testing (`import Testing`) for unit tests, XCUIAutomation for UI tests. Stats/track math always gets unit tests.

## Working in this repo

- Build/run with the Xcode MCP tools (`BuildProject`, `XcodeRefreshCodeIssuesInFile`, `RunSomeTests`). Prefer them to raw `xcodebuild`.
- Limit changes to what was asked. No drive-by refactors.
- Commit only when asked. Work directly on `main` and keep it buildable.
- Update the MVP checklist in `docs/product-brief.md` when a scope item lands.
