# Saltbook — Product Brief

Nov 7, 2026 · @Edouard

App Store: **Saltbook: Sailing Journal** · Display name on the Home Screen: **Saltbook**

## Vision

A beautiful, fun memory logbook for recreational sailors: every outing becomes a rich page with its track, notes, photos and conditions, captured with almost no effort on board.

- **Feels like:** a travel journal, not a spreadsheet. Memories first, data always present underneath.
- **Is not:** a navigation, routing or racing app. No chart plotting, no safety-critical features.
- **Core promise:** capture anything in seconds while sailing, get a lovely trip page afterward, share the story with friends and family.

## Who it's for and design principles

Recreational cruisers and coastal sailors on their own or chartered boats: day sails and coastal hops. On a multi-day cruise, each day's sail is its own trip (trips are limited to 8 hours, see Decisions). iPhone only for v1.

1. **Offline first.** Everything works with no signal at sea; sync and extras happen later.
2. **Capture in seconds.** Any input is at most two taps from the lock screen. Busy, wet or cold hands are the default case.
3. **Every input is equal.** Voice, typing and photos are all first-class; none is required.
4. **AI is a bonus, never a dependency.** The app is complete on any supported iPhone; on-device AI adds recaps where available.
5. **Beautiful by default.** A trip should look good without the user doing any layout work.
6. **All the info, quietly.** Track, times, distance and speed are always recorded and shown, without cluttering the memory view.

## Core experience

A trip has three moments; the app does the most work in the middle and the most delight at the end.

1. **Before: start a trip (under 10 seconds)**
   - Tap Start. Boat and crew are prefilled from last time; a trip title is optional and can be added later.
   - GPS tracking begins; a Live Activity appears on the lock screen.
2. **During: capture moments**
   - From the Live Activity, the Action button or the app: dictate, type or snap a photo.
   - One-tap quick events drop a timestamped, geolocated pin (see Inputs).
   - Everything becomes an entry on the trip timeline, placed on the map.
3. **After: the trip page**
   - Tap Stop whenever you decide, up to 8 hours after the start. Tracking can be paused and resumed in between (e.g. a lunch stop at anchor), and the app can suggest pausing when the boat has been still for a while. Paused time still counts toward the 8 hours.
   - The trip page appears immediately: map with track, timeline of entries, photos, stats, speed chart.
   - If supported and enabled, an AI recap is generated in the background and added when ready.
   - Edit anything, then share the trip story.

## Inputs

Four kinds of entry, all equal, all stamped automatically with time and position.

| Entry | How it's captured | Notes |
| --- | --- | --- |
| Voice note | Hold to talk from Live Activity, Action button or in-app | On-device transcription; original audio always kept for replay. Works on every device; transcription doesn't need the AI model. |
| Text note | Keyboard, with optional dictation | Quick field plus a fuller editor after the trip. |
| Photo / video | In-app camera, or imported later | Imported camera-roll shots are matched to the track by timestamp, so photos taken with the normal Camera app still land in the right place. |
| Quick event | One tap from a customizable grid | Examples: Departed, Anchored, Moored, Sails up, Reefed, Engine on/off, Wildlife, Swim stop, Lunch. Each is an icon on the map. |

Any entry can be edited, moved in time, or deleted after the trip. An entry can mix types, e.g. a photo with a voice caption.

## Data captured automatically

The "all the info" layer, recorded with zero user effort.

- **GPS track:** position, speed over ground, course. Adaptive sampling (denser when turning or changing speed, sparser on a steady course) to save battery and storage.
- **Speed:** speed over ground (SOG) in knots, recorded with every track point and lightly smoothed to remove GPS jitter.
  - During the trip: current speed shown large in the app and on the Live Activity, plus max speed so far.
  - On the trip page: a speed-over-time graph linked to the map (scrub one, the other follows), the track colored by speed, and the top-speed moment marked as a pin.
  - Stats: average speed (moving time only, excluding time at anchor), max speed (sustained over a few seconds, so a GPS spike doesn't count), and time spent per speed band.
  - Fun extras (later): personal records across trips (fastest trip, best max speed), shown as small badges.
- **Derived stats:** distance (nautical miles), duration, moving time, average and max speed, time at anchor.
- **Context:** start/end place names (reverse-geocoded when online), date, sunrise/sunset.
- **Manual trip info:** boat, crew, and optional fields such as wind and sea state as simple pickers (e.g. Beaufort scale), not free-form numbers.

Units: knots and nautical miles by default, changeable in Settings.

## Maps

A plain map with the track and entry pins; it's for remembering, not routing.

- Track drawn as a line, optionally colored by speed; entries shown as icons (photo thumbnails, event symbols, note markers).
- Tapping a pin opens the entry; scrubbing the timeline highlights the matching point on the track.
- **Map provider:** Apple MapKit. No third-party map SDK.
- **Offline:** recording never needs a map. For offline tiles, Saltbook relies on Apple Maps' own offline maps: the "Offline map area" row in Settings explains this and sends the user to Apple Maps to download their cruising area. Whether MapKit inside Saltbook uses those downloads must be checked on a real device. Either way, if tiles are missing at sea, the track still draws on a blank background and fills in once back online.
- **Explicitly out of scope:** nautical charts, depths, routing, waypoints, AIS.

## AI recap (optional, async)

An on-device recap that appears on the trip page when it's ready; the app never waits for it and never needs it.

### Availability

- Shown only when the Foundation Models system model reports available (eligible iPhone, Apple Intelligence on, model downloaded). Otherwise the feature is simply hidden, with no nagging.
- A settings toggle lets users turn it off even on supported devices.

### How it runs

1. When the trip ends, a background job is queued.
2. Each voice/text entry is summarized and tagged individually (small inputs fit the model's limited context window).
3. A final pass combines the per-entry results plus stats (distance, duration, places) into the recap.
4. Results are saved; the trip page shows a subtle "Recap ready" state. If the app is closed, the job resumes next launch.

### What it produces

- A short trip story (3–5 sentences) in the user's voice, editable.
- A title suggestion and a few highlight tags (anchorage, wildlife, swim, rough weather).
- Cleaned-up versions of long voice transcripts, with the original always kept.

**Rules:** the recap only uses what the user recorded, never invents facts; users can regenerate, edit or delete it; nothing leaves the device.

## Sharing: the trip story

The only export in v1: a good-looking trip story for friends and family, shared through the standard iOS share sheet.

- **Content:** title, date, map snapshot with the track, key stats (distance, duration, max speed), selected photos, the story text (written by the user or the AI recap).
- **Formats to start with:** a vertical image card (ideal for Messages, WhatsApp, Instagram stories) and a multi-page image set or PDF for trips with many entries.
- **Privacy controls before sharing:** choose which photos and notes to include; option to hide the start/end of the track (home marina).
- **Later, not now:** a public web link, GPX, formal PDF logbook.

## Design

Two modes of use need two feels: calm and editorial when browsing memories, big and bold when capturing on deck.

- **Light and dark modes**, following the system setting with a manual override. Dark mode doubles as the night-sail mode; consider an optional dimmed red-tint variant later.
- **Memory view:** photo-led trip cards, generous whitespace, nice typography, the track as a graphic element. Think travel journal.
- **Capture view:** large tap targets (wet fingers, motion), high contrast for direct sunlight, minimal text, haptic confirmation on every save.
- **Visual identity:** a restrained marine palette; color reserved for meaning (track speed, event types).
- **Accessibility:** Dynamic Type, VoiceOver labels on all controls, never rely on color alone.

Design mockups: see [design.md](design.md). Where this brief and the mockups disagree, the brief wins (see "Changes since the mockups" in design.md).

## Scope

### Milestone 1 (now)

The first build is one thin slice that works end to end, with no entries yet:

- [x] Xcode project (app target + unit and UI test targets), SwiftData store, named colors from design.md
- [x] Start trip: optional title, boat, crew, wind and sea state
- [x] Background GPS track with adaptive sampling; pause/resume; 8-hour limit with warnings and auto-end
- [x] Underway screen: live speed, max speed, distance, course, elapsed time, mini map, Pause and End (no capture grid yet)
- [x] Trips list and trip page: map with speed-colored track, stats, speed chart linked to the map
- [x] Settings: speed and distance units, appearance
- [x] Unit tests for track math and stats; simulated GPX tracks for the Simulator

### Deferred until after milestone 1

These stay in the v1 scope below, but are **not** part of milestone 1:

- **Entries:** voice (with on-device transcription), text, photo, quick events, and the timeline
- **Live Activity**, Action button and App Intents (Siri, Shortcuts)
- **Sharing** the trip story
- **AI recap**
- Export and import of all data as an archive

### Removed

- **Pressure / barometer recording is removed from the product altogether** (no `CMAltimeter`, no pressure on entries, no pressure curve or trend, no pressure units). The mockups still show it; ignore those parts.

### MVP (v1)

- [x] Trips: start/stop, boat and crew, trip list and trip page
- [x] Background GPS track with adaptive sampling, live speed, speed graph and speed stats
- [ ] Entries: voice (with on-device transcription), text, photo, quick events
- [ ] Live Activity and Action button shortcut for capture
- [ ] Plain map with track and pins, offline-tolerant
- [ ] Optional async AI recap on supported devices
- [ ] Shareable trip story (image card / PDF); export and import of all data as an archive
- [x] Light and dark modes

### Later

- Apple Watch capture and iCloud sync across devices
- Shared trips with crew contributing from their own phones
- Season stats (miles, hours under sail, places visited) and a "my waters" map of all trips
- Weather snapshot at departure; NMEA / Signal K instrument data
- GPX and formal PDF logbook export; iPad
- Other languages

**Not doing:** navigation, routing, nautical charts, racing analytics, pressure recording.

## Tech notes, risks and decisions

**Stack:** SwiftUI, SwiftData for local storage, Core Location (background updates), Speech framework for on-device transcription, Foundation Models for the recap, ActivityKit for the Live Activity, App Intents for the Action button and Siri, MapKit, Swift Charts.

| Risk | Mitigation |
| --- | --- |
| Battery drain from all-day GPS | Adaptive sampling; show estimated drain; test on a full day sail |
| Transcription in wind and engine noise | Test on a real boat early; keep audio; easy manual correction |
| Small on-device AI context window | Summarize entry by entry, then combine |
| AI unavailable on many iPhones | Feature hidden when unavailable; app complete without it |
| iOS may pause background location | Proper background mode setup; resume cleanly; warn if tracking stopped |
| A sail runs past the 8-hour limit | Warn ahead of time; auto-end saves everything; starting the next trip takes one tap |

### Decisions

- **Name:** Saltbook. App Store name "Saltbook: Sailing Journal".
- **Language:** English only for v1 (UI and voice transcription). Strings still go in a String Catalog so other languages can be added later.
- **Minimum iOS:** the app supports older iOS versions; only the AI recap requires iOS 26 and an Apple Intelligence iPhone. Minimum: iOS 17 (SwiftData, interactive Live Activities). Foundation Models and the newest Speech APIs are used behind availability checks, with the older on-device speech recognizer as fallback.
- **Business model:** free. No paid tier, no ads in v1.
- **Storage:** local only, no iCloud sync. Data is included in the user's normal iPhone backup; v1 includes an "export all my data" archive (trips, entries, photos, audio, tracks) saved via the Files app, plus import of that archive, so trips aren't lost with a phone.
- **Trip length: 8 hours maximum**, measured from the start and including paused time, to match the maximum life of a Live Activity. Default behavior (adjustable): a notification 30 minutes and 5 minutes before the limit, then the trip ends automatically and everything is saved. No multi-day trips, so there are no day separators or per-day stats.
- **Pressure:** removed altogether (see Scope).
- **At anchor:** the "At anchor" stat includes paused time as well as detected stops (under 0.5 kn for 3 minutes or more), since pausing is usually a stop at anchor. Neither counts as moving time.
- **Lock screen capture:** quick events are logged straight from the Live Activity. Voice and photo open the app (which may need a Face ID unlock); two taps is acceptable.
- **Action button:** exists only on iPhone 15 Pro and later, so the same actions are also exposed to Siri and Shortcuts (and Control Center on iOS 18+, behind an availability check).
- **Maps:** MapKit, with Apple Maps' offline maps for offline tiles (see Maps).

### Open

- **Bundle ID:** not chosen yet. A placeholder is used until then; change it before the first TestFlight build.
- **Apple Developer account:** none yet. Until then, builds use a free personal team: device installs expire after 7 days, and some capabilities may not be available.
