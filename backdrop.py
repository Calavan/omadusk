#!/usr/bin/env python3
"""What a wallpaper looks like, small: 64 by 36 colors, for words that must be
readable on it. One line of JSON for each picture named, kept in ~/.cache.

Reads local pictures only, with ImageMagick. A picture that cannot be read gives
no line, and the lock is then drawn in the theme's own colors.
"""
import hashlib, json, os, subprocess, sys, tempfile
from pathlib import Path

WIDE, HIGH, KEEP = 64, 36, 600
VIDEOS = {".mp4", ".m4v", ".mov", ".webm", ".mkv", ".avi"}
folder = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "omadusk/backdrops"


def still(path):
    """A video's own first picture, as Omarchy's lock prepares it."""
    if path.suffix.lower() not in VIDEOS:
        return path
    poster = Path(os.environ.get("OMARCHY_PATH", "/usr/share/omarchy")) / "shell/plugins/lock/poster.sh"
    out = subprocess.run(["bash", str(poster), str(path)], capture_output=True, text=True, timeout=20).stdout.strip()
    return Path(out) if out else path


def key(path):
    """By what is in it: a theme's pictures are copied anew at every change."""
    size = path.stat().st_size
    h = hashlib.sha256(f"1 {WIDE} {HIGH} {size}".encode())
    with open(path, "rb") as f:
        h.update(f.read(65536))
        f.seek(max(0, size - 65536))
        h.update(f.read(65536))
    return h.hexdigest()[:32]


def look(path):
    path = still(path)
    kept = folder / (key(path) + ".json")
    try:
        found = json.loads(kept.read_text())
        if len(found["cells"]) == WIDE * HIGH * 6:
            os.utime(kept)
            return found
    except (OSError, ValueError, KeyError, TypeError):
        pass
    run = subprocess.run(["magick", "-limit", "thread", "2", f"{path}[0]", "-auto-orient", "-colorspace", "sRGB", "-alpha", "remove",
                          "-format", "%w %h\n", "-write", "info:-", "-resize", f"{WIDE}x{HIGH}!", "-depth", "8", "rgb:-"],
                         capture_output=True, timeout=30)
    size, _, cells = run.stdout.partition(b"\n")
    if len(cells) != WIDE * HIGH * 3:
        return None
    found = {"size": [int(n) for n in size.split()], "cells": cells.hex()}
    folder.mkdir(parents=True, exist_ok=True)
    fd, temp = tempfile.mkstemp(dir=folder)
    with os.fdopen(fd, "w") as f:
        json.dump(found, f)
    os.replace(temp, kept)
    old = sorted(folder.glob("*.json"), key=lambda p: p.stat().st_mtime, reverse=True)[KEEP:]
    for p in old:
        p.unlink(missing_ok=True)
    return found


for name in sys.argv[1:]:
    try:
        found = look(Path(name))
    except (OSError, ValueError, subprocess.SubprocessError):
        found = None
    if found:
        print(json.dumps({"path": name, **found}), flush=True)
