#!/usr/bin/env python3
"""Print the current weather from the forecast the Linecast bar widget saved.

Never uses the network. Prints nothing when there is no usable forecast.
"""
import hashlib, json, os, sys, time
from pathlib import Path

LIMIT = 1_000_000


def read(path):
    with open(path, "rb") as f:
        data = f.read(LIMIT + 1)
    if len(data) > LIMIT:
        raise ValueError("too large")
    return json.loads(data)


def main():
    home = Path(os.environ["HOME"])
    folder = Path(os.environ.get("XDG_CACHE_HOME") or home / ".cache") / "linecast/weather"
    files = sorted(folder.glob("forecast_*.json"), key=lambda p: p.stat().st_mtime, reverse=True)
    try:
        # The widget's own city, not one that was only looked up in its panel.
        place = read(Path(os.environ.get("XDG_CONFIG_HOME") or home / ".config") / "linecast/config.json")["location"]
        lng = place.get("lng", place.get("lon", place.get("longitude")))
        key = hashlib.md5(f"{place.get('lat', place.get('latitude')):.4f},{lng:.4f}".encode()).hexdigest()[:8]
        files = [f for f in files if f.name.startswith(f"forecast_{key}_")] or files
    except (OSError, ValueError, KeyError, TypeError, AttributeError):
        pass
    if not files:
        return
    data, saved = read(files[0]), files[0].stat().st_mtime
    hourly, now = data["hourly"], time.time()
    local = time.strftime("%Y-%m-%dT%H:00", time.gmtime(now + data["utc_offset_seconds"]))
    # The saved forecast's value for this hour is better than an older "current".
    i = hourly["time"].index(local)
    hour = int(local[11:13])
    print(json.dumps({"temperature": float(hourly["temperature_2m"][i]), "code": int(hourly["weather_code"][i]),
                      "unit": "C" if "C" in data["hourly_units"]["temperature_2m"] else "F",
                      "night": hour < 7 or hour >= 19, "at": int(saved)}))


try:
    main()
except (OSError, ValueError, KeyError, TypeError, IndexError) as error:
    print(f"no weather: {error}", file=sys.stderr)
