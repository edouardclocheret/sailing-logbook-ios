# Simulated tracks

GPX files for testing recording in the Simulator. They aren't part of the app target.

- `BlockIslandRun.gpx`: about 50 minutes. Harbour exit, a gusty reach, an 8.5 kn burst held for 2 minutes (the top speed), a 6-minute anchor stop, then a slow leg.
- `HarborLoop.gpx`: 12 minutes of tacking every 2 minutes at about 5 kn.

## Playing a track

Start a trip in the app first, then use either option.

**From Terminal (works however the app was launched):**

```
python3 SimulatedTracks/play_gpx.py SimulatedTracks/HarborLoop.gpx
```

Ctrl-C stops playback and clears the location. `--speedup 4` plays 4× faster, but the app then sees 4× the speed, so use it to check the flow, not the numbers.

**From Xcode:** run the app with ⌘R, then choose Debug › Simulate Location › Add GPX File to Workspace… and pick a file. Don't add it to a target. The menu is greyed out unless Xcode's debugger is attached to the app (launched with ⌘R, not from the home screen) and Edit Scheme › Run › Options › Allow Location Simulation is on.

## Launch arguments (debug builds)

- `-sampleData` fills a throwaway store with three sample trips.
- `-uiTesting` starts with an empty throwaway store.
