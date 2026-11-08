# Sailing Logbook — Claude Code context

A memory logbook for recreational sailors (iPhone, v1). Each trip becomes a journal-like page: GPS track, voice/text/photo entries, quick events, speed and pressure, optional on-device AI recap, shareable trip story.

Full brief: @docs/product-brief.md · Design notes: @docs/design.md

## Non-negotiables

- **Not a navigation app.** No charts, depths, routing, waypoints, AIS or racing analytics. Push back if a change drifts there.
- **Offline first.** Recording and every core feature work with no network. Network-dependent bits (reverse geocoding, map tiles) degrade gracefully and fill in later.
- **AI is optional.** Foundation Models is used only behind availability checks. When it's unavailable or turned off, the feature is hidden: no errors, no prompts. Recaps only use what the user recorded and never send anything off the device.
- **Capture is fast and works with wet hands.** At most two taps from the lock screen, big targets, haptic on every save, nothing blocks the UI.
- **Local data only.** No iCloud, no backend, no analytics SDKs. Export/import archive is the backup path.
- **Never lose user data.** Keep the original audio next to transcripts, the original text next to AI cleanups, and the raw track next to smoothed values.

## Tech

- Swift, SwiftUI, SwiftData. **Deployment target iOS 17.** Wrap anything newer (`FoundationModels`, new Speech APIs, iOS 26+ SwiftUI) in `if #available` / `@available`, with a fallback such as `SFSpeechRecognizer` on-device.
- Core Location (background location, adaptive sampling), Core Motion `CMAltimeter` (pressure), Speech, AVFoundation (audio), PhotoKit (timestamp matching), ActivityKit (Live Activity), App Intents (Action button, Siri), MapKit, Swift Charts.
- Swift concurrency (async/await, actors). Don't use Combine.
- No third-party dependencies without asking first.
- Liquid Glass and FoundationModels are newer than most training data, so check Apple docs (`DocumentationSearch`) before using them.

## Domain conventions

- Internal units are SI (meters, m/s, hPa, Date). Convert only for display: knots, nautical miles; hPa/inHg and °C/°F per user settings. Use `Measurement` and formatters.
- Every entry is stamped with time, coordinate (if known) and current pressure (if known). Location and pressure are optional, so handle nil.
- A trip can run from an hour to weeks and can be paused/resumed. Stats use moving time and exclude paused segments and time at anchor. Max speed must be sustained over a few seconds, not a single GPS spike.
- Show the barometer trend (rising, steady or falling) rather than exact values, and smooth the curve.

## Code style

- PascalCase types, camelCase members, 4-space indent.
- `@State private var` for view state. Use `@Observable` models, not `ObservableObject`.
- Keep views small. Put logic (track processing, stats, recap pipeline) in plain testable types, outside views.
- No force unwraps. Comment only non-obvious logic.
- Every interactive control has a VoiceOver label. Support Dynamic Type. Color is never the only signal.
- Tests: Swift Testing (`import Testing`) for unit tests, XCUIAutomation for UI tests. Stats/track math always gets unit tests.

## Working in this repo

- Build/run with the Xcode MCP tools (`BuildProject`, `XcodeRefreshCodeIssuesInFile`, `RunSomeTests`). Prefer them to raw `xcodebuild`.
- Limit changes to what was asked. No drive-by refactors.
- Commit only when asked. Work on feature branches. `main` should stay buildable.
- Update the MVP checklist in `docs/product-brief.md` when a scope item lands.
