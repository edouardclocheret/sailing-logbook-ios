# Design

Source of truth: the Claude Design mockups "Sailing Logbook — iPhone Screens" (Nov 2026, made before the app was named Saltbook), exported into this repo so they're versioned with the code.

- `docs/design/png/` holds screenshots at 390 × 844 pt, @2x. Read these first to see what a screen looks like.
- `docs/design/screens/` holds the static HTML for each screen. Use it for exact values: colors, sizes, spacing, copy, accessibility labels. Links between screens work when the files are opened in a browser.
- The original interactive artifact is at https://claude.ai/code/artifact/f7d62aaa-ef52-415a-80d9-2443c2ac10b1 (requires login).

The mockups are web approximations of native iOS. Build them with native SwiftUI components (`List` / `Form` in `.insetGrouped` style, sheets, `Toggle`, segmented `Picker`, SF Symbols, `Map`, Swift Charts), not pixel-for-pixel copies. Use the HTML for layout intent and tokens, and let the system handle chrome, Dynamic Type and dark mode.

## Changes since the mockups

The product changed after the mockups were made. These rules override the PNG and HTML files, which stay as they were.

- **No pressure anywhere** (removed from the product):
  - 02 Start a trip: footer becomes "GPS track is recorded. No signal needed."
  - 03 Live Activity: drop the pressure stat; keep nm and max kn.
  - 04 Underway: the Pressure tile becomes **Avg speed**.
  - 05 Quick events: footer becomes "One tap drops a pin with time and position."
  - 06 Voice note: drop the pressure chip.
  - 07 Trip page: no Pressure card. Timeline subtitles show the place only, no hPa.
  - 09 Settings: Units are Speed and Distance only. Pressure is gone, and Temperature goes too because nothing in v1 uses it.
- **Trips last at most 8 hours.** No multi-day trips: ignore "Newport overnight · Oct 4–5 · 2 days" on 01 Trips. Trips in the list always show a duration.
- **Settings › Offline map area** explains that offline maps come from Apple Maps and opens Apple Maps to download an area. Saltbook doesn't download tiles itself.
- **Milestone 1** builds 01, 02, 04 (without the capture grid or the last-event toast), 07 (without Recap and Timeline) and 09 (Units and Appearance only). The rest comes later; see Scope in the brief.

## Two feels

- **Memory view** (browsing trips): calm, editorial, photo-led cards, generous whitespace, track as a graphic element. Light grouped background in the mockups. Screens 01, 02, 07, 08, 09.
- **Capture view** (on deck): big tap targets, high contrast for sunlight, minimal text, haptic confirmation on every save. Always dark (true black). Screens 03, 04, 05, 06.

Color is reserved for meaning (speed, event types) and is never the only signal.

## Screens

This table describes the mockups as drawn. Apply "Changes since the mockups" above when building.

| # | Screen | File | Reached from | Key elements |
| --- | --- | --- | --- | --- |
| 01 | Trips (Logbook) | `01-trips` | App launch | Large title "Logbook" with eyebrow "Season 2026 · 14 trips", Settings button. A hero card for the latest trip: track map with speed-colored line, start/end and entry pins, "Latest" chip, then title, route, and 3 stats (distance, duration, top speed). Trips grouped by month in an inset list (56 pt track thumbnail, title, "date · nm · duration", chevron). Pinned **Start trip** capsule on a blurred bottom bar. |
| 02 | Start a trip | `02-start-trip` | Start trip | Sheet titled "New trip" with Cancel. Optional title ("Add later, or let the recap suggest one"). Boat & Crew rows, prefilled from the last trip (boat "Seabird · J/30", crew initials avatars plus a + button). Optional conditions: Wind as a Beaufort segmented control 0–6+ with a label ("Force 3 · Gentle breeze"), Sea state as Calm / Slight / Moderate / Rough. Footer: "GPS track and pressure are recorded. No signal needed." **Start sailing** primary button. |
| 03 | Lock screen Live Activity | `03-live-activity` | System | Header: app icon, "Underway" with a green dot, elapsed time. Large SOG "6.4 kn", plus nm, max kn, and pressure with trend arrow ("1014 → hPa steady"). Three buttons: Voice, Photo, Event. |
| 04 | Underway (capture) | `04-underway` | Start sailing / Live Activity | Black background. Status pill "● Underway 2:14:08", Pause (circle) and **End** (red capsule). Hero SOG at 120 pt with "Speed over ground · max 7.9 kn" (max in orange). 3 tiles: Distance, Course, Pressure (with "steady →"). Dark mini-map with track, current position and a toast for the last event ("✓ Sails up · 11:38"). 2 × 2 capture grid: **Voice** (blue, "Hold to talk"), Photo, Note, Events. |
| 05 | Quick events | `05-quick-events` | Events tile / Live Activity | Dark sheet, "Quick events" with a close button. A confirmation toast at the top ("✓ Anchored logged 12:05"). 3 × 3 grid of 112 pt tiles, each a colored circle icon with a label; the last-tapped tile gets a green 2 pt border. Footer: "One tap drops a pin with time, position and pressure." **Customize grid** button. |
| 06 | Voice note | `06-voice-note` | Hold Voice | Cancel, red timer pill "● 0:07". Eyebrow "Transcribing on device". Live transcript at 30 pt: confirmed words in white, words still being recognized in gray. Context chips: time, coordinate, SOG, pressure. Waveform (recorded bars red, remaining gray). 132 pt red mic button: "Release to save", "Slide up to cancel · audio is always kept". |
| 07 | Trip page | `07-trip-page` (scrolls, 1900 pt) | Trip card / End | Full-bleed map header with back, Edit and Share buttons, a "Top 7.9 kn" callout on the track and a Slow/Fast speed legend. Sheet-style content: date eyebrow, title, "route · boat · crew". A 3 × 2 stat grid: Distance, Duration, Moving, Avg speed, **Top speed** (orange), At anchor. **Recap** card (sparkle icon, "Written on device", story text, tag chips, Edit / Regenerate). **Speed** chart ("Drag to scrub the map", top-speed marker, shaded anchor period, speed-band bar with % per band). **Pressure** card (curve, "↘ Falling slowly" badge, plain-language note). **Timeline**: time column, colored event circle, title and subtitle; voice entries show the quote plus an audio player; photo entries show a 2-up grid. |
| 08 | Share trip story | `08-share-story` | Share on trip page | Sheet "Share story" with Cancel. Segmented control: Story card / Pages (PDF). A live preview of the dark navy vertical card: track map, date, title, 3 stats, 2 photos, story text. Options: Photos ("2 of 6 ›"), Include story text, Hide start and end ("Keeps your home marina private."). With hiding on, the ends of the track draw dashed and faded. **Share** primary button. |
| 09 | Settings | `09-settings` | Gear on Trips | Units (Speed, Distance, Pressure, Temperature). Capture (Quick events "9 shown", Action button "Voice note", Appearance "System"). Trip recaps toggle with the footer "Written on your iPhone after each trip, from what you recorded. Nothing leaves the device." Maps & data: Offline map area, Export all data…, Import archive…. |

Not in the mockups yet: the photo capture flow, the text note editor, the entry detail/edit view, the paused-trip state, the "Recap ready" state, empty states (first launch, no trips), the onboarding/permission flow, and light/dark variants of the memory screens. Design those in the same language, and ask before inventing a new pattern.

## Palette

The neutrals are the iOS system colors. In code, use the semantic SwiftUI colors (`Color(.systemGroupedBackground)`, `.primary`, `.secondary`, `Color(.separator)` …) rather than the hex values, so dark mode and Increase Contrast work for free. Define the brand and meaning colors as asset-catalog colors with light and dark variants. When a dark variant shows "—", the mockups don't define one yet: propose one and check contrast.

### Neutrals

| Token | Light | Dark (capture) | Used for |
| --- | --- | --- | --- |
| `background` | `#F2F2F7` | `#000000` | Screen background (grouped) |
| `surface` | `#FFFFFF` | `#1C1C1E` | Cards, list sections, stat tiles |
| `surfaceRaised` | — | `#2C2C2E` | Capture tiles, quick-event tiles, sheet buttons |
| `label` | `#1C1C1E` | `#FFFFFF` | Primary text |
| `secondaryLabel` | `#6C6C70` | `#8E8E93` | Captions, stat labels, metadata |
| `tertiaryLabel` | `#AEAEB2` | `#636366` | Chevrons, placeholders |
| `separator` | `#E5E5EA` | `#3A3A3C` | Row dividers, chart gridlines |

### Brand

| Token | Light | Dark | Used for |
| --- | --- | --- | --- |
| `navy` | `#0B2540` | — | Primary buttons (Start trip, Start sailing, Share), boat icon, Sails up event, share card background |
| `accent` | `#0062CC` (pressed `#004A99`) | `#0A84FF` | Links, Cancel / Done, Departed event, recap sparkle |
| `accentTint` | `#EEF3FB` | — | Recap icon badge background |
| `lockScreenSea` | `#0E2A47` | | Live Activity mockup background (illustration only) |

### Meaning

| Token | Light | Dark | Meaning |
| --- | --- | --- | --- |
| `speedSlow` | `#8DB8EC` | `#8DB8EC` | Track and band under 4 kn |
| `speedMedium` | `#2F6FD6` | `#4C8FF0` | Track and band 4–6 kn |
| `speedFast` | `#E8590C` | `#FF9F0A` | Track and band over 6 kn, top-speed marker |
| `topSpeedText` | `#B8460A` | `#FF9F0A` | "Top speed" value, "max" in the underway header |
| `recording` / `live` | `#34C759` | `#30D158` | "Underway" dot, toggles on, saved toast check, selected quick event |
| `recordingVoice` | — | `#FF453A` (waveform `#FF6961`) | Voice record button, timer pill, End button |
| `mapWater` | `#D9E8F5` | `#0C1C2C` | Map placeholder and thumbnail water |
| `mapLand` | `#EEF0E6` | `#1A2B22` | Map placeholder land |

The speed bands (< 4, 4–6, > 6 kn) are the mockup values. They should probably be relative to the boat or trip, so treat them as a default, not a rule.

### Event types

One color and one icon per event, used on the quick-event grid, the map pins and the timeline. Always show the icon and label, never the color alone.

| Event | Capture (dark) | Timeline (light) | Suggested SF Symbol |
| --- | --- | --- | --- |
| Departed | `#0A84FF` | `#0062CC` | `arrow.right` |
| Anchored | `#30D158` | `#30A14E` | `anchor` |
| Moored | `#5E5CE6` | `#5E5CE6` | `ferry` / custom bollard |
| Sails up | `#F2F2F7` (navy glyph) | `#0B2540` | `sailboat` |
| Reefed | `#FF9F0A` | — | custom |
| Engine on/off | `#8E8E93` | — | `engine.combustion` |
| Wildlife | `#64D2FF` | — | `fish` / `bird` |
| Swim stop | `#40C8E0` | — | `figure.pool.swim` |
| Lunch | `#FFD60A` | — | `fork.knife` |
| Voice note | — | `#0B6E4F` (also the green pin on the map) | `mic.fill` |
| Photo | — | `#3C6E91` | `camera.fill` |

The capture and timeline colors don't fully match (Anchored is `#30D158` vs `#30A14E`, Departed is `#0A84FF` vs `#0062CC`). Treat them as the dark and light variants of one color per event when you build `EventKind`.

## Typography

The mockups use SF Pro (system font) throughout. Map the sizes to Dynamic Type text styles so everything scales. Use tabular figures for all numbers (`.monospacedDigit()`): the mockups set `tabular-nums` on every stat.

| Mockup | Size / weight | SwiftUI |
| --- | --- | --- |
| Hero SOG (underway) | 120 / bold, tight tracking | Custom size scaled with `@ScaledMetric`, `.monospacedDigit()` |
| Live Activity SOG | 52 / bold | `.system(size: 52, weight: .bold)` (the Live Activity doesn't scale with Dynamic Type) |
| Large title ("Logbook", "Settings", trip title) | 34 / bold, -0.02em | `.largeTitle.bold()` |
| Voice transcript | 30 / semibold | `.title.weight(.semibold)` |
| Card title ("Block Island run") | 22 / bold | `.title2.bold()` |
| Section header ("October", "Timeline") | 20 / bold | `.title3.bold()` |
| Stat value | 17–20 / semibold, unit at 13 | `.headline` + `.footnote` unit |
| Row title / body | 17 / regular–semibold | `.body` / `.headline` |
| Subtitle / metadata | 14–15 / regular, secondary | `.subheadline` |
| Timeline subtitle, chart notes | 13 / regular | `.footnote` |
| Eyebrow ("SEASON 2026", "SATURDAY, NOVEMBER 1") | 13 / semibold, uppercase, +0.04em | `.footnote.weight(.semibold)` + `.textCase(.uppercase)` + `.tracking` |
| Stat label, chips | 12 / regular | `.caption` |

## Shape and spacing

- Screen side margin: 16 pt. Gap between cards: 16–24 pt. Card padding: 14–16 pt.
- Corner radii (continuous): hero card 22, list sections and cards 18, capture tiles 20–24, list thumbnails 12, chips and capsule buttons fully rounded.
- Primary button: 56 pt tall capsule, navy, 17 semibold, soft navy shadow. Pinned to the bottom over a material bar (`.bar` / `.ultraThinMaterial`, or Liquid Glass on iOS 26+ behind `#available`).
- Hit targets: at least 44 pt everywhere. Capture view: tiles ≥ 104 pt, voice button 104 pt (132 pt halo), quick events 112 pt.
- Shadows: subtle and only on light surfaces (`0 1 2 / 4%` plus `0 8 24 / 6%` on cards). No shadows in the capture view; separate with surface color instead.
- Map graphics: track 4 pt with round caps; start = white circle with a dark stroke, end = filled dark circle; entry pins are 26–30 pt with a white ring.

## Behavior shown in the mockups

- The selected quick event gets a border and a toast "✓ {event} logged {time}". Pair it with a success haptic.
- Voice: hold to record, release to save, slide up to cancel. Show the transcript live, with words still in flight dimmed. Audio is always kept.
- Speed chart and map are linked: drag the chart to scrub the map.
- Share preview updates live with the toggles. "Hide start and end" fades and dashes the track ends.
- AI recap UI ("Recap" card, "Trip recaps" setting) appears only when Foundation Models is available (see CLAUDE.md).
