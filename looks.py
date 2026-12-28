#!/usr/bin/env python3
"""Make lock screen and screensaver looks of your own; MAKE-LOOKS.md explains how.

    looks.py now                       the wallpaper and theme in use, and where looks go
    looks.py options [NAME...]         what can be set, and to what
    looks.py check [FILE...]           what is wrong with your files, or with these
    looks.py preview NAME [FILE.png]   a picture of one of your looks (--size 3440x1440)
    looks.py export NAME               one you kept in the app under Saved, as a look for a file

It only writes the picture that preview makes. Nothing is locked or changed.
"""
import argparse, json, os, re, subprocess, sys, tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
HOME = Path(os.environ["HOME"])
OWN = HOME / ".config/omarchy/omadusk-looks"
SHELL = Path(os.environ.get("OMARCHY_PATH", "/usr/share/omarchy")) / "shell"
THEMES = HOME / ".config/omarchy/themes"


def catalog(*extra):
    run = subprocess.run(["python3", "-I", str(HERE / "settings/catalog.py"), *extra], capture_output=True, text=True)
    if run.returncode:
        sys.exit("The themes could not be read:\n" + run.stderr)
    return json.loads(run.stdout)


def bench(job, window=False):
    """Asks the app's own code, in a program of its own without a window."""
    with tempfile.TemporaryDirectory(prefix="omadusk-looks-") as work:
        for item in SHELL.iterdir():
            if item.name != "shell.qml":
                (Path(work) / item.name).symlink_to(item)
        (Path(work) / "lock").symlink_to(HERE)
        (Path(work) / "shell.qml").symlink_to(HERE / "settings/Bench.qml")
        out = Path(work) / "answer.json"
        env = dict(os.environ, OMADUSK_LOOKS_JOB=json.dumps(dict(job, answer=str(out))), OMARCHY_PATH=str(SHELL.parent), QSG_DISTANCEFIELD_ANTIALIASING="gray")
        if not window:
            env["QT_QPA_PLATFORM"] = "offscreen"
        elif not env.get("WAYLAND_DISPLAY"):
            sys.exit("A preview needs your desktop: run this in a terminal on it, not over SSH.")
        try:
            run = subprocess.run(["quickshell", "--no-color", "--path", work], env=env, capture_output=True, text=True, timeout=25)
            return json.loads(out.read_text())
        except subprocess.TimeoutExpired as e:
            told = [l for l in (e.stdout or b"").decode(errors="replace").splitlines() if ("WARN" in l or "ERROR" in l) and "scanner" not in l]
            sys.exit("\n".join(["It took too long and was stopped."] + told[-8:]))
        except (OSError, ValueError):
            told = [l for l in (run.stdout + run.stderr).splitlines() if "ERROR" in l or "rror:" in l]
            sys.exit("The app's own code gave no answer:\n" + "\n".join(told or ["(it said nothing)"])[-2000:])


def entries(pack):
    return [("look", e) for e in pack["looks"]] + [("screensaver", e) for e in pack["screensavers"]]


def now(_):
    c = catalog()
    print(f"theme      {c['theme']}\nwallpaper  {c['wallpaper']}")
    known = next((f"{t['value']}/{w['label']}" for t in c["themes"] if t["value"] == c["theme"] for w in t["wallpapers"] if w["label"] == Path(c["wallpaper"]).name), None)
    if known:
        print(f"picture    {known}      (write it like this in a file)")
    print(f"looks go   {OWN}/ANY-NAME.json")
    print(f"           or {THEMES}/{c['theme']}/omadusk.json, to share them with that theme")
    for pack in c["packs"]:
        print(f"found      {pack['file']}: " + (", ".join(e["name"] for _, e in entries(pack)) or "nothing that can be used"))


def allowed(o):
    if "values" in o: return " | ".join(map(str, o["values"]))
    if "range" in o: return f"{o['range'][0]} to {o['range'][1]}"
    if "flag" in o: return "true | false"
    if "paint" in o or "color" in o: return "a color: #ffcc00, or a name from: looks.py options colors"
    if "picture" in o: return "a path to a picture"
    if "text" in o: return f"a text, at most {o['text']} characters"
    return ""


def options(a):
    o, want = bench({"what": "options"}), a.names
    if not want:
        print("DESIGNS, for \"design\" (those with a scene of their own need no picture)")
        for d in o["designs"]:
            print(f"  {d['id']:10} {d['name']:16} {'draws: ' + d['scene'] if d['scene'] != 'wallpaper' else 'your picture':16} shows {', '.join(d['pieces'])}")
        print("\nLOOK, everything in \"look\" (each has a value already; set only what should differ)")
        for name, one in o["look"].items():
            if name not in ("design", "parts", "picture", "tones", "layout", "position", "clock", "date", "avatar", "avatarPath", "weather", "nowPlaying", "ring", "video"):
                print(f"  {name:12} {allowed(one)}")
        print("\nPIECES, in \"look\": {\"parts\": { ... }}: " + ", ".join(o["pieces"]))
        print("  More about one: looks.py options clock")
        print("\nFONTS, for \"font\": " + ", ".join(o["fonts"]) + ", or any font installed here")
        return
    for name in want:
        if name == "colors":
            print("ink, soft, accent, urgent, warning, white, black, " + ", ".join(o["hues"]) + ", or #rrggbb")
        elif name in o["pieces"]:
            print(f"{name}, in \"parts\"")
            for k, one in o["pieces"][name].items():
                print(f"  {k:10} {allowed(one)}")
        elif name in o["look"]:
            print(f"{name}: {allowed(o['look'][name])}")
        elif any(d["id"] == name for d in o["designs"]):
            print(json.dumps(next(d for d in o["designs"] if d["id"] == name), indent=2))
        else:
            sys.exit(f"There is no {name!r}. See: looks.py options")


def packs_of(files):
    if not files:
        return catalog()["packs"]
    out = []
    for f in files:
        path = Path(f).expanduser().resolve()
        if not path.is_file():
            sys.exit(f"There is no file {path}")
        theme = path.parent.name if path.name == "omadusk.json" else ""
        out += catalog("pack", str(path), theme)["packs"]
    return out


def check(a):
    packs, bad = packs_of(a.files), 0
    if not packs:
        print(f"There are no files with looks yet. Put one in {OWN}")
    found = iter(bench({"what": "check", "entries": [e for p in packs for _, e in entries(p)]}) if any(entries(p) for p in packs) else [])
    for pack in packs:
        print(pack["file"])
        for m in pack["problems"]:
            bad += 1; print("  ✗ " + m)
        for kind, e in entries(pack):
            wrong = next(found); bad += len(wrong)
            print(f"  {'✗' if wrong else '✓'} {kind} “{e['name']}”")
            for m in wrong:
                print("      " + m)
    print("Everything can be used." if packs and not bad else f"{bad} to put right." if bad else "")
    return 1 if bad else 0


def preview(a):
    packs = packs_of([a.file] if a.file else [])
    hit = next(((p, k, e) for p in packs for k, e in entries(p) if e["name"].lower() == a.name.lower()), None)
    if not hit:
        sys.exit(f"There is no look named {a.name!r}. There are: " + (", ".join(e["name"] for p in packs for _, e in entries(p)) or "none yet"))
    pack, kind, e = hit
    c = catalog()
    if a.size:
        width, height = map(int, a.size.lower().split("x"))
    else:
        width, height = 1920, 1080
        try:
            m = next(m for m in json.loads(subprocess.run(["hyprctl", "monitors", "-j"], capture_output=True, text=True, timeout=5).stdout) if m["focused"])
            width, height = round(m["width"] / m["scale"]), round(m["height"] / m["scale"])
            if m["transform"] % 2: width, height = height, width
        except (OSError, ValueError, KeyError, StopIteration, subprocess.SubprocessError):
            pass
    if not (300 <= width <= 8000 and 300 <= height <= 8000):
        sys.exit("The size has to be from 300x300 to 8000x8000.")
    image = Path(a.image).expanduser().resolve()
    if image.suffix.lower() != ".png" or not image.parent.is_dir():
        sys.exit("The picture has to be a .png in a folder that exists.")
    paper = e["album"][0]["picture"] if e["album"] else c["wallpaper"]
    lines = subprocess.run(["python3", "-I", str(HERE / "backdrop.py"), paper], capture_output=True, text=True).stdout.splitlines()
    entry = lambda name: next((t for t in c["themes"] if t["value"] == name), None)
    ok = bench({"what": "preview", "entry1": e, "saver": kind == "screensaver", "fromTheme": pack["theme"] != "", "entry": entry(e["album"][0]["theme"] or c["theme"]) if e["album"] else None,
                "current": entry(c["theme"]), "wallpaper": c["wallpaper"], "map": lines[0] if lines else "", "width": width, "height": height, "image": str(image)}, window=True)
    if not ok:
        sys.exit("The picture could not be saved.")
    print(f"{image}  ({width}x{height}, {kind} “{e['name']}”)")


def export(a):
    try:
        kept = json.loads((HOME / ".config/omarchy/omadusk-mine.json").read_text())
    except (OSError, ValueError):
        sys.exit("Nothing was kept yet. In the app: Saved, a name, Keep this one.")
    def where(path):
        m = re.search(r"/themes/([^/]+)/backgrounds/([^/]+)$", path) or re.search(r"/omarchy/backgrounds/([^/]+)/([^/]+)$", path)
        return f"{m[1]}/{m[2]}" if m else path
    for kind, inner in (("looks", "look"), ("savers", "saver")):
        for one in kept.get(kind, []):
            if one.get("name", "").lower() != a.name.lower():
                continue
            v = one[inner]
            look = {k: x for k, x in (v if inner == "look" else v.get("own", {})).items() if k not in ("picture", "tones")}
            out = {"name": one["name"]}
            album = [where(p["picture"]) for p in v.get("album", [])] if inner == "saver" else []
            single = (v if inner == "look" else v.get("own", {})).get("picture")
            if album: out["pictures"] = album
            elif single: out["picture"] = where(single)
            out["look"] = look
            print(json.dumps({"omadusk": 1, "name": "My looks", "looks" if inner == "look" else "screensavers": [out]}, indent=2, ensure_ascii=False))
            return
    sys.exit(f"Nothing named {a.name!r} was kept. There are: " + ", ".join(x["name"] for k in ("looks", "savers") for x in kept.get(k, [])))


parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
sub = parser.add_subparsers(required=True, metavar="")
sub.add_parser("now").set_defaults(run=now)
p = sub.add_parser("options"); p.add_argument("names", nargs="*"); p.set_defaults(run=options)
p = sub.add_parser("check"); p.add_argument("files", nargs="*"); p.set_defaults(run=check)
p = sub.add_parser("preview"); p.add_argument("name"); p.add_argument("image", nargs="?", default="look.png"); p.add_argument("--size"); p.add_argument("--file"); p.set_defaults(run=preview)
p = sub.add_parser("export"); p.add_argument("name"); p.set_defaults(run=export)
a = parser.parse_args()
sys.exit(a.run(a))
