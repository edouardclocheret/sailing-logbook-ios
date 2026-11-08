#!/usr/bin/env python3
"""Plays a GPX track into the booted iOS Simulator in real time.

Works without Xcode's debugger: it moves the Simulator's location to each waypoint
at the time offsets in the file. Usage:

    python3 SimulatedTracks/play_gpx.py SimulatedTracks/HarborLoop.gpx [--speedup 4]

Ctrl-C stops playback and clears the simulated location.
"""
import argparse
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from datetime import datetime


def waypoints(path):
    ns = {"gpx": "http://www.topografix.com/GPX/1/1"}
    root = ET.parse(path).getroot()
    points = root.findall("gpx:wpt", ns) or root.findall("wpt")
    result = []
    for point in points:
        stamp = point.find("gpx:time", ns)
        if stamp is None:
            stamp = point.find("time")
        when = datetime.fromisoformat(stamp.text.replace("Z", "+00:00"))
        result.append((float(point.get("lat")), float(point.get("lon")), when))
    return result


def set_location(lat, lon):
    subprocess.run(
        ["xcrun", "simctl", "location", "booted", "set", f"{lat},{lon}"],
        check=True,
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("gpx")
    parser.add_argument("--speedup", type=float, default=1.0, help="play faster than real time")
    args = parser.parse_args()

    points = waypoints(args.gpx)
    if not points:
        sys.exit("No <wpt> elements with <time> found.")

    start = points[0][2]
    began = time.monotonic()
    try:
        for index, (lat, lon, when) in enumerate(points):
            due = (when - start).total_seconds() / args.speedup
            delay = due - (time.monotonic() - began)
            if delay > 0:
                time.sleep(delay)
            set_location(lat, lon)
            print(f"\r{index + 1}/{len(points)}  {lat:.5f}, {lon:.5f}", end="", flush=True)
        print("\nDone. The location stays at the last point.")
    except KeyboardInterrupt:
        subprocess.run(["xcrun", "simctl", "location", "booted", "clear"])
        print("\nStopped and cleared the simulated location.")


if __name__ == "__main__":
    main()
