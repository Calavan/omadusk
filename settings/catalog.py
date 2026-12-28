#!/usr/bin/env python3
"""What the app needs to know about this PC.

    catalog.py                 the themes with their wallpapers and colors, the
                               looks people made (see MAKE-LOOKS.md), and what is
                               ready in ~/.cache, as JSON
    catalog.py pack FILE THEME  the looks in one file, for looks.py
    catalog.py small FILE...   light copies of wallpapers for the app to show; a
                               line of JSON for each as it is ready

Nothing here goes on the internet, and only the cache is written to.
"""
import hashlib, json, os, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

PICTURES = {".jpg", ".jpeg", ".png", ".gif", ".bmp", ".webp"}
VIDEOS = {".mp4", ".m4v", ".mov", ".webm", ".mkv", ".avi"}
home = Path(os.environ["HOME"])
stock = Path(os.environ.get("OMARCHY_PATH", "/usr/share/omarchy")) / "themes"
mine, extra = home / ".config/omarchy/themes", home / ".config/omarchy/backgrounds"
current = home / ".local/state/omarchy/current"
cache = Path(os.environ.get("XDG_CACHE_HOME") or home / ".cache") / "omadusk"
light, shots = cache / "light", cache / "shots"
app = Path(__file__).resolve().parent.parent


def read(path):
    try:
        return path.read_text()
    except (OSError, UnicodeDecodeError):
        return ""


def moves(path):
    """"video" if it is one; "loops" or "intros" if its theme has a clip for it (see clip.py)."""
    if path.suffix.lower() in VIDEOS:
        return "video"
    return next((kind for kind in ("loops", "intros") if any((path.parent / kind / (path.stem + end)).is_file() for end in VIDEOS)), "")


# ---- Light copies: a 6K wallpaper takes a quarter of a second to read, each time ----

WIDE = 1600


def copy_of(path):
    """Where a picture's light copy belongs; another file in its place has another."""
    at = os.stat(path)
    return light / (hashlib.sha256(f"1 {WIDE} {os.path.basename(path)} {at.st_mtime_ns} {at.st_size}".encode()).hexdigest()[:32] + ".jpg")


def lighten(path):
    try:
        out = copy_of(path)
        if not out.is_file():
            fd, temp = tempfile.mkstemp(dir=light, suffix=".jpg")
            os.close(fd)
            try:
                subprocess.run(["magick", "-limit", "thread", "2", "-define", f"jpeg:size={WIDE * 2}x{WIDE * 2}", f"{path}[0]", "-auto-orient", "-colorspace", "sRGB",
                                "-background", "black", "-alpha", "remove", "-resize", f"{WIDE}x>", "-strip", "-quality", "90", temp], check=True, capture_output=True, timeout=60)
                os.replace(temp, out)
            finally:
                Path(temp).unlink(missing_ok=True)
        return path, str(out)
    except (OSError, subprocess.SubprocessError):
        return path, path   # the picture itself then


def prune(folder, most):
    old = sorted(folder.iterdir(), key=lambda p: p.stat().st_mtime, reverse=True)[most:]
    for p in old:
        p.unlink(missing_ok=True)


for folder in (light, shots):
    folder.mkdir(parents=True, exist_ok=True)
if sys.argv[1:2] == ["small"]:
    os.nice(10)
    with ThreadPoolExecutor(min(4, max(1, (os.cpu_count() or 2) // 2))) as pool:
        for path, out in pool.map(lighten, sys.argv[2:]):
            print(json.dumps([path, out]), flush=True)
    prune(light, 800)
    sys.exit()


# ---- Looks people made ----

# Themes bring theirs in omadusk.json; a person's own are files in this folder.
# The app only ever reads them, so no update of it can change them.
MAKE = 1        # the newest version of such a file that is understood here
own_looks = home / ".config/omarchy/omadusk-looks"


def load_pack(path, theme, files):
    """One file, with its pictures found. What cannot be used is told, not raised."""
    pack = {"file": str(path), "theme": theme, "name": theme.replace("-", " ").title() if theme else path.stem.replace("-", " ").title(), "looks": [], "screensavers": [], "problems": []}
    wrong = pack["problems"].append
    try:
        if path.stat().st_size > 1_000_000:
            raise ValueError("it is larger than 1 MB")
        raw = json.loads(path.read_text())
        if not isinstance(raw, dict):
            raise ValueError("it has to be an object, { ... }")
    except (OSError, ValueError) as e:
        wrong(f"The file could not be read: {e}")
        return pack
    version = raw.get("omadusk")
    if version != MAKE:
        wrong(f"It says \"omadusk\": {json.dumps(version)}, and this OmaDusk reads version {MAKE}" + (". Update OmaDusk" if isinstance(version, int) and version > MAKE else ""))
        return pack
    if isinstance(raw.get("name"), str) and raw["name"].strip():
        pack["name"] = raw["name"].strip()[:60]
    for key in raw.keys() - {"omadusk", "name", "by", "looks", "screensavers"}:
        wrong(f"\"{key}\" is not known and does nothing")

    def picture(value, where):
        if not isinstance(value, str) or not value:
            return wrong(f"{where}: \"picture\" has to be \"theme/file.webp\"" + ("" if theme else " or a path to a file"))
        if not theme and value.startswith(("/", "~/")):
            full = str(home / value[2:]) if value.startswith("~/") else value
            found = {"theme": "", "picture": full} if os.path.isfile(full) else None
        else:
            at, _, name = value.rpartition("/")
            found = files.get(((at or theme), name))
            found = {"theme": at or theme, "picture": found} if found else None
        if not found:
            return wrong(f"{where}: the picture {value} is not on this computer")
        if Path(found["picture"]).suffix.lower() not in PICTURES:
            return wrong(f"{where}: {value} is not a picture")
        return found

    for kind, most in (("looks", 60), ("screensavers", 60)):
        entries = raw.get(kind, [])
        if not isinstance(entries, list):
            wrong(f"\"{kind}\" has to be a list, [ ... ]")
            continue
        seen = set()
        for i, e in enumerate(entries[:most]):
            name = e.get("name") if isinstance(e, dict) else None
            where = f"{kind}, number {i + 1}" + (f" ({name})" if isinstance(name, str) else "")
            if not isinstance(name, str) or not name.strip() or len(name) > 40:
                wrong(f"{where}: it needs a \"name\" of at most 40 characters")
                continue
            if name in seen:
                wrong(f"{where}: another one has the same name")
                continue
            if not isinstance(e.get("look", {}), dict) or not isinstance(e.get("clock", {}), dict):
                wrong(f"{where}: \"look\" and \"clock\" have to be objects")
                continue
            for key in e.keys() - {"name", "about", "picture", "pictures", "look", "spot", "clock", "alive"}:
                wrong(f"{where}: \"{key}\" is not known and does nothing")
            one = {"name": name.strip(), "about": e["about"][:120] if isinstance(e.get("about"), str) else "", "look": e.get("look", {}), "clock": e.get("clock", {}), "alive": e.get("alive") is True}
            many = e.get("pictures") if kind == "screensavers" else None
            if many is not None and not isinstance(many, list):
                wrong(f"{where}: \"pictures\" has to be a list")
                continue
            if many is None and "picture" not in e:
                one["album"] = []   # a drawn scene, or the wallpaper in use
            else:
                one["album"] = [p for p in (picture(v, where) for v in (many[:40] if many is not None else [e["picture"]])) if p]
                if not one["album"]:
                    continue
            spot = e.get("spot")
            if spot is not None:
                if not isinstance(spot, dict) or any(type(spot.get(k)) not in (int, float) or not 0 <= spot[k] <= 1 for k in "xyw") or not one["album"]:
                    wrong(f"{where}: \"spot\" needs a picture, and x, y and w from 0 to 1")
                    continue
                try:
                    out = subprocess.run(["magick", "identify", "-format", "%w %h\n", one["album"][0]["picture"] + "[0]"], capture_output=True, text=True, timeout=20).stdout.split()
                    one["spot"], one["size"] = {k: spot[k] for k in "xyw"}, [int(out[0]), int(out[1])]
                except (OSError, subprocess.SubprocessError, IndexError, ValueError):
                    wrong(f"{where}: the size of the picture could not be read")
                    continue
            seen.add(name)
            pack[kind].append(one)
    return pack


# ---- Themes ----

names = {p.name for root in (stock, mine) if root.is_dir() for p in root.iterdir() if p.is_dir()}
active = read(current / "theme.name").strip()
names |= {active} - {""}   # in use, even if its folder has since gone
themes = []
for name in sorted(names):
    # The same order Omarchy builds a theme in: its own files, then the user's.
    found = {}
    for folder in (stock / name / "backgrounds", mine / name / "backgrounds", extra / name):
        if folder.is_dir():
            for f in folder.iterdir():
                if f.is_file() and f.suffix.lower() in PICTURES | VIDEOS:
                    found[f.name] = str(f)
    if name == active:
        roots = [current / "theme"]
    else:
        roots = [mine / name, stock / name]
    colors = next((str(r / "colors.toml") for r in roots if (r / "colors.toml").is_file()), "")
    shell = next((str(r / "shell.toml") for r in roots if (r / "shell.toml").is_file()), "")
    themes.append({"value": name, "label": name.replace("-", " ").title(), "colors": read(Path(colors)) if colors else "",
                   "shell": read(Path(shell)) if shell else "",
                   "wallpapers": [{"value": found[n], "label": n, "moves": moves(Path(found[n]))} for n in sorted(found)]})
wallpaper = os.path.realpath(current / "background")

files = {(t["value"], w["label"]): w["value"] for t in themes for w in t["wallpapers"]}
packs = []
if sys.argv[1:2] == ["pack"]:   # one file only, for looks.py
    print(json.dumps({"packs": [load_pack(Path(sys.argv[2]), sys.argv[3], files)]}))
    sys.exit()
if own_looks.is_dir():
    packs += [load_pack(f, "", files) for f in sorted(own_looks.glob("*.json"))[:40]]
for name in sorted(names):
    f = next((r / name / "omadusk.json" for r in (mine, stock) if (r / name / "omadusk.json").is_file()), None)
    if f:
        packs.append(load_pack(f, name, files))

have, copies = set(os.listdir(light)), {}
for path in [wallpaper, *files.values(), *(p["picture"] for k in packs for e in k["looks"] + k["screensavers"] for p in e["album"])]:
    try:
        copy = copy_of(path)
    except OSError:
        continue
    if copy.name in have:
        copies[path] = str(copy)
prune(shots, 500)
# Small pictures are drawn again after a change to what draws them.
version = hashlib.sha256()
for f in sorted(app.rglob("*")):
    if f.suffix in (".qml", ".js", ".qsb") and f.parent != app / "settings" and f.name != "Service.qml" or f.name in ("Thumb.qml", "Scene.qml"):
        version.update(f.name.encode() + f.read_bytes())
print(json.dumps({"theme": active, "wallpaper": wallpaper, "themes": themes, "packs": packs, "light": copies,
                  "shots": {"folder": str(shots), "have": [n for n in os.listdir(shots) if n.endswith(".png")], "version": version.hexdigest()[:16]}}))
