#!/usr/bin/env python3
"""Every test, side by side, on hidden desktops. Takes under a minute."""
import difflib, json, os, re, shutil, signal, subprocess, sys, tempfile, time, traceback
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from nest import Nest, PASSWORD, ROOT, SHELL

PLUGIN = ROOT.parent
SHOTS = Path(tempfile.mkdtemp(prefix="dusk-shots-"))
FULL = dict(avatar=True, ring=True, effect="rain", nowPlaying="full", quotes="lock")
SONG = ("A <b>song</b>", "Someone", "https://example.invalid/cover.png")


def same(a, b):
    r = subprocess.run(["magick", "compare", "-metric", "AE", "-fuzz", "2%", str(a), str(b), "null:"], capture_output=True, text=True)
    return float(r.stderr.split()[0])


def unlocks(n, wrong=True):
    """A wrong password must keep it locked; the right one must open it."""
    if wrong:
        n.type("not it")
        n.wait(lambda: "Error while authenticating" in n.logs(), "the wrong password to be refused")
        time.sleep(0.4)
        s = n.status()
        assert s["locked"] and s["secure"] and not s["authenticating"], s
    n.type(PASSWORD)
    n.wait(lambda: not n.status()["locked"], "the unlock")
    assert not n.problems(), n.problems()


def layout(name):
    def test():
        with Nest(settings={"everywhere": {"layout": name, **FULL}}, song=SONG) as n:
            n.lock()
            time.sleep(1)
            unlocks(n)
            # And again: nothing may be left over from the first time.
            n.lock()
            unlocks(n, wrong=False)
    test.__name__ = f"layout_{name}"
    return test


def design(name):
    """Every design takes a wrong and a right password, on a wide, a small and a tall screen."""
    def test():
        look = {"design": name, "screenOff": 60, "weather": True, "typing": "ripples"}
        for size in ("3440x1440", "1366x768", "1080x1920"):
            with Nest(settings={"everywhere": look}, size=size, theme="catppuccin-latte" if size == "1366x768" else None) as n:
                n.lock()
                time.sleep(1.8)
                n.shot(SHOTS / f"design-{name}-{size}.png")
                n.type("abcdef", enter=False)
                time.sleep(0.3)
                n.shot(SHOTS / f"design-{name}-{size}-typed.png")
                n.cmd("wtype", *["-k", "BackSpace"] * 6)
                unlocks(n)
                assert same(SHOTS / f"design-{name}-{size}.png", SHOTS / f"design-{name}-{size}-typed.png") > 100, "the dots must show"
    test.__name__ = f"design_{name}"
    return test


def broken_design_shows_stock():
    """A design that cannot be drawn leaves Omarchy's own lock, which still opens."""
    with Nest(patch=lambda p: (p / "Stage.qml").write_text("import QtQuick\nItem { nonsense"), settings={"everywhere": {"design": "tiles"}}) as n, \
            Nest(plugin=SHELL / "plugins/lock") as stock:
        for m, name in ((n, "broken-design"), (stock, "broken-design-stock")):
            m.lock()
            time.sleep(1.2)
            m.shot(SHOTS / f"{name}.png")
        assert same(SHOTS / "broken-design.png", SHOTS / "broken-design-stock.png") < 150   # the edges of the letters, which are plain here
        n.type(PASSWORD)
        n.wait(lambda: not n.status()["locked"], "the unlock")


def stock_picture():
    with Nest(plugin=SHELL / "plugins/lock") as n:
        n.lock()
        time.sleep(1.2)
        n.shot(SHOTS / "stock.png")


def broken(file, text):
    def test():
        def patch(plugin):
            (plugin / file).write_text(text)
        with Nest(patch=patch) as n:
            n.lock()
            time.sleep(1.2)
            n.shot(SHOTS / f"broken-{file}.png")
            n.type("not it")
            n.wait(lambda: "Error while authenticating" in n.logs(), "the wrong password to be refused")
            time.sleep(0.4)
            assert n.status()["locked"]
            n.type(PASSWORD)
            n.wait(lambda: not n.status()["locked"], "the unlock")
    test.__name__ = f"broken_{file}_shows_stock"
    return test


def damaged_settings():
    with Nest(settings="{ not json") as n:
        n.lock()
        unlocks(n)


def monitor_sleeps_and_returns():
    with Nest(settings={"everywhere": {"layout": "big", **FULL}}) as n:
        n.lock()
        n.cmd("swaymsg", "output HEADLESS-1 power off")
        time.sleep(1)
        n.cmd("swaymsg", "output HEADLESS-1 power on")
        time.sleep(0.5)
        assert n.status()["secure"]
        # Unplugged and plugged back in, as some monitors do when they sleep.
        # The pause matters: Sway, unlike Hyprland, drops a lock whose frame was
        # still in flight when a second size arrived (see README).
        n.cmd("swaymsg", "create_output")
        time.sleep(0.3)
        n.cmd("swaymsg", "output HEADLESS-1 disable")
        time.sleep(0.7)
        assert n.status()["secure"]
        n.cmd("swaymsg", "output HEADLESS-1 enable")
        time.sleep(0.7)
        assert n.status()["secure"]
        unlocks(n)


def screen_off_delay():
    with Nest(settings={"everywhere": {"screenOff": 15}}) as slow, Nest() as quick, \
            Nest(settings={"everywhere": {"screenOff": 0}}) as always:
        for n in (slow, quick, always):
            n.lock()
        time.sleep(6.5)
        assert "display off" in quick.calls(), quick.calls()
        assert "display off" not in slow.calls(), slow.calls()
        time.sleep(11)
        assert "display off" in slow.calls(), slow.calls()
        assert "display off" not in always.calls(), always.calls()
        unlocks(slow)


def video_wallpaper():
    clip = SHOTS / "clip.mp4"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", "color=red:size=640x360:rate=30:duration=0.5",
                    "-f", "lavfi", "-i", "color=lime:size=640x360:rate=30:duration=20", "-f", "lavfi", "-i", "sine=duration=20",
                    "-filter_complex", "[0][1]concat=n=2:v=1[v]", "-map", "[v]", "-map", "2:a", "-pix_fmt", "yuv420p", str(clip)], check=True)
    look = {"design": "hush", "dim": 0, "blur": 0, "video": True}
    with Nest(settings={"everywhere": look}, background=clip) as n:
        n.lock()
        time.sleep(3)
        n.shot(SHOTS / "video.png")
        r, g, b = map(float, subprocess.run(["magick", str(SHOTS / "video.png"), "-crop", "200x200+1500+300", "-resize", "1x1!", "-format",
                                             "%[fx:r] %[fx:g] %[fx:b]", "info:"], capture_output=True, text=True).stdout.split())
        assert g > 0.7 and r < 0.3, ("the video should be past its red start", r, g, b)
        time.sleep(4)
        assert "display off" in n.calls()
        unlocks(n)


SETTINGS_MAIN = (PLUGIN / "settings/Settings.qml").read_text().replace("  FileDialog {", """  IpcHandler {
    target: "test"
    function set(key: string, value: string): void { root.set(key, JSON.parse(value)) }
    function scope(value: string): void { root.setScope(value) }
    function saver(changes: string): void { root.setSaver(JSON.parse(changes)) }
    function times(start: int, lock: int): void { root.setTimes(start, lock) }
    function press(what: string): void { root[what]() }
    function setKind(kind: string): void { root.pick(kind === "stock" ? "stock" : root.values.design) }
    function page(on: bool): void { root.saverPage = on }
    function pick(key: string): void { root.pick(key) }
    function picture(path: string, theme: string): void { root.setPicture(path, root.entryFor(theme)) }
    function group(name: string): void { if (root.saverPage) saverHolder.item.tab = name; else lockPage.piece = name }
    function choices(): string { return JSON.stringify({ saver: root.saver, times: root.times, saved: root.savedTimes, changed: root.saverChanged, drawn: saverLook.values }) }
    function look(): string { return JSON.stringify({ values: root.values, kind: root.lockKind, switching: root.switching, notice: root.lockNotice, stockView: root.lockKind === "stock", theme: root.theme, wallpaper: look.wallpaper, ready: root.ready, scope: root.scope, others: root.others, changed: root.changed, picked: root.picked, window: window.color.toString(), tones: look.tones.background.toString() }) }
  }
  FileDialog {""", 1)


class App:
    """The settings window on a hidden desktop, and the files it writes."""
    def __init__(self, n):
        self.n = n
        self.file, self.shell = n.home / ".config/omarchy/omadusk.json", n.home / ".config/omarchy/shell.json"
        n.wait(lambda: self.look()["ready"], "the settings window")

    def __call__(self, *a):
        r = self.n.cmd("quickshell", "ipc", "--path", str(self.n.conf), "call", "test", *a)
        assert r.returncode == 0, r.stdout + r.stderr

    look = lambda self: json.loads(self.n.ipc("look", target="test"))
    choices = lambda self: json.loads(self.n.ipc("choices", target="test"))
    saved = lambda self: json.loads(self.file.read_text())

    def until(self, check, what):
        self.n.wait(check, what, 4)


def settings_window_saves():
    looks = {"version": 1, "everywhere": {}, "themes": {"gruvbox": {"hours": "24"}}, "wallpapers": {}}
    with Nest(main=SETTINGS_MAIN, theme="nord", settings=looks, files={".config/omarchy/shell.json": '{"plugins": [{"id": "io.github.calavan.omadusk"}]}'}) as n:
        app = App(n)
        before = app.file.read_text()
        app("pick", "big")
        assert app.look()["changed"] and app.file.read_text() == before, "a preview must not save"
        app("scope", "wallpaper")
        app("press", "saveLock")
        app.until(lambda: app.saved()["wallpapers"], "the save")
        assert list(app.saved()["wallpapers"].values()) == [{"design": "big"}] and app.saved()["themes"] == looks["themes"]
        s = app.look()
        assert (s["picked"], s["scope"], s["changed"]) == ("big", "wallpaper", False), s
        # Always means always: nothing kept from before may hide it.
        app("scope", "everywhere")
        app("press", "saveLock")
        app.until(lambda: app.saved()["everywhere"] == {"design": "big"}, "the save for everything")
        assert not app.saved()["themes"] and not app.saved()["wallpapers"] and not app.look()["changed"]
        # A picture brings its theme's colors, and the next design keeps both.
        window = app.look()["window"]
        path = str(next((SHELL.parent / "themes/gruvbox/backgrounds").glob("*.jpg")))
        app("picture", path, "gruvbox")
        app("pick", "tall")
        s = app.look()
        assert s["values"]["picture"] == path and s["values"]["tones"] and s["tones"] == "#282828", s
        assert s["window"] == window != "#282828", "the app keeps the desktop's colors"
        app("press", "saveLock")
        app.until(lambda: app.saved()["everywhere"].get("design") == "tall", "the design")
        assert app.saved()["everywhere"]["picture"] == path
        app("press", "previousLock")
        app.until(lambda: app.saved()["everywhere"]["design"] == "big", "the one before")
        app("press", "previousLock")
        app.until(lambda: app.saved()["everywhere"].get("design") == "tall", "and back again")
        app("set", "dim", "50")
        app("press", "undoLock")
        assert not app.look()["changed"]
        assert not n.problems(), n.problems()


def settings_pages_are_separate():
    """Each page saves, undoes and restores only its own part."""
    old = {"version": 1, "everywhere": {"effect": "rain"}, "themes": {"nord": {"dim": 5}}, "wallpapers": {},
           "saver": {"kind": "look", "source": "own", "clock": False, "date": False, "quote": False, "brightness": 80, "stockEffect": "fireworks",
                     "own": {"clock": "flip", "effect": "fog", "blur": 45, "speed": 0, "layout": "dock"}}}
    shell = {"version": 1, "keep": [1], "plugins": [{"id": "io.github.calavan.omadusk"}], "idle": {"screensaver": 150, "lock": 300, "other": 7}}
    with Nest(main=SETTINGS_MAIN, theme="nord", settings=old, files={".config/omarchy/shell.json": json.dumps(shell)}, size="1500x900") as n:
        app = App(n)
        lock = lambda: {k: app.saved()[k] for k in ("everywhere", "themes", "wallpapers")}
        # What was saved by the version before is still there.
        c = app.choices()
        assert c["saver"]["own"] == {"design": "glide", "parts": {"clock": {"show": False}, "date": {"show": False}}, "shade": "none", "motion": "pan", "pace": "slow",
                                     "blur": 45, "quotes": "off", "effect": "fog"} and c["saver"]["brightness"] == 80 and not c["changed"], c
        n.shot(SHOTS / "app-lock.png")
        app("page", "true")
        time.sleep(1.5)
        for group in ("mood", "effect", "color", "text", "movement", "when", "rest"):
            app("group", group)
            time.sleep(0.25)
            n.shot(SHOTS / f"app-saver-{group}.png")
        # Nothing is written before Save, on either page.
        before = app.file.read_text(), app.shell.read_text()
        app("saver", '{"kind": "none", "brightness": 60}')
        app("times", "600", "300")
        app("set", "dim", "33")
        assert app.choices()["times"] == {"start": 600, "lock": 900} and app.choices()["changed"] and app.look()["changed"]
        assert (app.file.read_text(), app.shell.read_text()) == before
        # Saving the screensaver leaves the lock's draft and looks alone.
        app("press", "saveSaver")
        app.until(lambda: app.saved()["saver"]["kind"] == "none" and json.loads(app.shell.read_text())["idle"]["lock"] == 900, "the screensaver")
        assert lock() == {k: old[k] for k in lock()}, app.saved()
        assert json.loads(app.shell.read_text()) == {**shell, "idle": {"screensaver": 600, "lock": 900, "other": 7}}
        app.until(lambda: not app.choices()["changed"], "the page to be clean")
        assert app.look()["changed"] and app.look()["values"]["dim"] == 33
        # Saving the lock leaves the screensaver's draft and choices alone.
        saver = app.saved()["saver"]
        app("saver", '{"kind": "stock"}')
        app("press", "saveLock")
        app.until(lambda: lock()["themes"] == {"nord": {"design": "classic", "motion": "still", "dim": 33}}, "the lock")
        assert app.saved()["saver"] == saver and app.choices()["saver"]["kind"] == "stock" and app.choices()["changed"]
        app("press", "undoSaver")
        assert app.choices()["saver"]["kind"] == "none"
        # One save back, each for itself.
        app("press", "previousSaver")
        app.until(lambda: app.saved()["saver"]["kind"] == "look" and json.loads(app.shell.read_text())["idle"]["lock"] == 300, "the screensaver before")
        assert lock()["themes"] == {"nord": {"design": "classic", "motion": "still", "dim": 33}}
        saver = app.saved()["saver"]
        app("press", "previousLock")
        app.until(lambda: lock()["themes"] == {"nord": {"dim": 5}}, "the lock before")
        assert app.saved()["saver"] == saver
        app("press", "defaultSaver")
        c = app.choices()
        assert c["saver"]["kind"] == "stock" and c["times"] == {"start": 150, "lock": 300} and app.saved()["saver"] == saver, "only after Save"
        app.until(lambda: True, "")
        app("saver", '{"kind": "stock"}')
        time.sleep(0.3)
        n.shot(SHOTS / "app-saver-stock.png")
        assert not n.problems(), n.problems()


def settings_return_to_omarchys_lock():
    """The original lock is one choice and a save away, and so is the way back."""
    looks = {"version": 1, "everywhere": {"layout": "big"}, "themes": {}, "wallpapers": {}}
    shell = {"version": 1, "plugins": [{"id": "io.github.calavan.omadusk"}], "idle": {"screensaver": 150, "lock": 300}}
    def patch(plugin):   # a stand-in: tests/hyprland.py runs the real one
        (plugin / "switch.sh").write_text("""#!/bin/bash
sleep 0.7
f=$HOME/.config/omarchy/shell.json
[[ ! -e $HOME/fail ]] || exit 1
jq --arg k "$1" '.plugins = (if $k == "own" then [{id: "io.github.calavan.omadusk"}] else [] end)' "$f" >"$f.new" && mv "$f.new" "$f"
""")
    with Nest(main=SETTINGS_MAIN, theme="nord", settings=looks, files={".config/omarchy/shell.json": json.dumps(shell)}, size="1500x900", patch=patch) as n:
        app = App(n)
        plugins = lambda: json.loads(app.shell.read_text())["plugins"]
        app.until(lambda: app.look()["kind"] == "own" and not app.look()["stockView"], "our lock to be the one in use")
        saver = app.choices()["saver"]
        time.sleep(1)
        n.shot(SHOTS / "app-lock-own.png")
        app("setKind", "stock")
        s = app.look()
        assert s["changed"] and s["stockView"] and plugins(), "nothing changes before Save"
        app("press", "undoLock")
        assert app.look()["kind"] == "own" and not app.look()["changed"]
        app("setKind", "stock")
        app("press", "saveLock")
        assert app.look()["switching"]
        app.until(lambda: not app.look()["switching"] and not plugins(), "the switch")
        time.sleep(0.5)
        s = app.look()
        assert (s["kind"], s["changed"], s["notice"]) == ("stock", False, "Omarchy's own lock screen is on."), s
        n.shot(SHOTS / "app-lock-stock.png")
        assert {k: app.saved()[k] for k in looks} == looks and app.choices()["saver"] == saver, "looks and screensaver stay"
        app("press", "previousLock")
        app.until(lambda: plugins() and app.look()["kind"] == "own" and not app.look()["switching"], "going back one save")
        assert app.saved()["everywhere"] == {"layout": "big"} and not app.look()["changed"]
        (n.home / "fail").touch()
        app("setKind", "stock")
        app("press", "saveLock")
        app.until(lambda: "did not work" in app.look()["notice"], "the failure to be said")
        assert app.look()["kind"] == "own" and plugins()
        assert not n.problems(), n.problems()


def screensaver_times_are_guarded():
    with tempfile.TemporaryDirectory() as d:
        config = Path(d, ".config/omarchy/shell.json")
        config.parent.mkdir(parents=True)
        env = {**os.environ, "HOME": d, "XDG_RUNTIME_DIR": d}
        go = lambda *a: subprocess.run(["bash", str(PLUGIN / "saver/timing.sh"), *a], env=env, capture_output=True).returncode
        start = '{"version":1,"idle":{"screensaver":150,"lock":300}}'
        config.write_text(start)
        for bad in (("300", "300"), ("300", "200"), ("150", "0"), ("0", "300"), ("5", "300"), ("150", "x"), ("150",), ("-1", "300")):
            assert go(*bad) != 0 and config.read_text() == start, bad
        assert go("60", "120") == 0 and json.loads(config.read_text())["idle"] == {"screensaver": 60, "lock": 120}
        config.write_text('{"version":1,"idle":{"screensaver":150,"lock":0}}')
        assert go("300", "0") == 0 and json.loads(config.read_text())["idle"]["lock"] == 0, "a lock that was off stays off"
        config.write_text("{ broken")
        assert go("60", "120") != 0 and config.read_text() == "{ broken"


def omarchy_effects_are_known():
    said = subprocess.run(["/usr/lib/omarchy-screensaver/omarchy-screensaver", "--headless", "--frames", "1", "--effect", "?"],
                          capture_output=True, text=True)
    have = re.search(r"have: ([a-z, ]+)", said.stdout + said.stderr).group(1).split(", ")
    ours = re.search(r"STOCK_EFFECTS = (\[.*?\])", (PLUGIN / "LookModel.js").read_text(), re.S).group(1)
    assert json.loads(ours) == have


def screensaver_changes_effect():
    """Two effects take turns; the second shows after its two minutes."""
    main = (PLUGIN / "saver/shell.qml").read_text().replace("rate: root.rate", "rate: root.rate\n        onEffectChanged: console.log(\"effect is \" + effect)")
    settings = {"everywhere": {"effect": "fog"}, "saver": {"kind": "look", "vary": 2, "effects": ["snow", "water", "nonsense"]}}
    with Nest(main=main, settings=settings, size="860x360", env={"OMADUSK_SAVER_RATE": "60"}) as n:
        time.sleep(8.5)
        seen = re.findall(r"effect is (\w+)", n.logs())
        seen = seen[seen.index("snow" if "snow" in seen else "water"):]
        assert len(seen) >= 3 and set(seen) == {"snow", "water"} and all(a != b for a, b in zip(seen, seen[1:])), seen
        assert not n.problems(), n.problems()


def saver_picture_of_its_own():
    """Its picture is used while it is there, and the desktop's if it is gone."""
    for name, color in (("red", "xc:red"), ("lime", "xc:lime")):
        subprocess.run(["magick", "-size", "640x360", color, str(SHOTS / f"{name}.png")], check=True)
    main = (PLUGIN / "saver/shell.qml").read_text()
    plain = {"kind": "look", "own": {"blur": 0, "clock": "off", "date": "off", "quotes": "off"}}
    seen = []
    for wallpaper in (SHOTS / "red.png", SHOTS / "gone.png", ""):
        with Nest(main=main, settings={"saver": {**plain, "wallpaper": str(wallpaper)}}, background=SHOTS / "lime.png", size="860x360") as n:
            time.sleep(3)
            n.shot(SHOTS / "own-picture.png")
            r, g, b = average(SHOTS / "own-picture.png", "200x100+300+100")
            seen.append("red" if r > 0.5 > g else "lime" if g > 0.5 > r else (r, g, b))
            assert not n.problems(), n.problems()
    assert seen == ["red", "lime", "lime"], seen


def screensaver_tours():
    """One picture after another, dark in between; one that is gone is passed over in the dark."""
    for name in ("red", "lime", "blue"):
        subprocess.run(["magick", "-size", "640x360", f"xc:{name}", str(SHOTS / f"{name}.png")], check=True)
    plain = {"design": "glide", "shade": "none", "parts": {"clock": {"show": False}, "date": {"show": False}}}
    saver = {"kind": "look", "each": 45, "own": plain, "album": [{"picture": str(SHOTS / f"{n}.png")} for n in ("red", "lime", "blue")]}
    main = (PLUGIN / "saver/shell.qml").read_text()
    with Nest(main=main, settings={"saver": saver}, background=SHOTS / "lime.png", size="860x360", env={"OMADUSK_SAVER_RATE": "10"}) as n:
        seen, end = [], time.time() + 17
        while time.time() < end:
            n.shot(SHOTS / "tour.png")
            rgb = average(SHOTS / "tour.png", "200x100+300+100")
            now = "dark" if max(rgb) < 0.05 else ("red", "lime", "blue")[rgb.index(max(rgb))] if max(rgb) > 0.6 and sorted(rgb)[1] < 0.1 else ""
            if now and now != (seen or [""])[-1]:
                seen.append(now)
        assert set(seen) == {"dark", "red", "lime", "blue"}, seen
        lit = [s for s in seen if s != "dark"]
        order = ["red", "lime", "blue"]
        assert all(order[(order.index(a) + 1) % 3] == b for a, b in zip(lit, lit[1:])), seen
        assert "dark" in seen[1:-1] and not n.problems(), (seen, n.problems())


def animation(course, first, order, name):
    """Plays a clip from `first` to the picture, or back from it, and says whether what is left moves on."""
    folder = SHOTS / name
    (folder / "intros").mkdir(parents=True)
    # Red, then green, ending on the picture: green with a white bar, to see it move by.
    subprocess.run(["magick", "-size", "1280x720", "xc:lime", "-fill", "white", "-draw", "rectangle 600,0 680,720", str(folder / "a.png")], check=True)
    subprocess.run(["magick", "-size", "1280x720", "xc:red", *first, str(folder / "red.png")], check=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-loop", "1", "-t", "2", "-i", str(folder / "red.png"), "-loop", "1", "-t", "2", "-i", str(folder / "a.png"),
                    "-filter_complex", "[0][1]xfade=duration=1:offset=1,fps=24,format=yuv420p", str(folder / "intros/a.mp4")], check=True)
    cache = SHOTS / f"{name}-cache"
    made = subprocess.run(["python3", "-I", str(PLUGIN / "clip.py"), "15" + ("back" if course == "down" else ""), str(folder / "a.png"), str(SHOTS / "none.png")], env={**os.environ, "XDG_CACHE_HOME": str(cache)}, capture_output=True, text=True)
    *still, rough, smooth = made.stdout.split()
    assert len(still) == (0 if course == "up" else 2 if first else 1), made
    assert "-rough-" in rough and Path(smooth).is_file() and not made.stderr, made
    length = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", smooth], capture_output=True, text=True).stdout)
    assert 16 < length < 18, length
    own = {"design": "glide", "shade": "none", "motion": "clip", "course": course, "play": 15, "pace": "fast", "parts": {"clock": {"show": False}, "date": {"show": False}}}
    def ready(plugin):
        (plugin.parent.parent / "home/.cache").mkdir(exist_ok=True)
        (plugin.parent.parent / "home/.cache/omadusk").symlink_to(cache / "omadusk")
    with Nest(main=(PLUGIN / "saver/shell.qml").read_text(), settings={"saver": {"kind": "look", "own": own}}, background=folder / "a.png", size="1280x720", patch=ready) as n:
        seen, start = [], time.time()
        while time.time() - start < 27:
            n.shot(SHOTS / f"{name}.png")
            r, g, b = average(SHOTS / f"{name}.png", "200x200+100+200")
            now = "red" if r > 0.6 and g < 0.2 else "green" if g > 0.6 and r < 0.2 else ""
            if now and now != (seen or [""])[-1]:
                seen.append(now)
            if time.time() - start > 19 and not (SHOTS / f"{name}-a.png").exists():
                shutil.copy(SHOTS / f"{name}.png", SHOTS / f"{name}-a.png")
            time.sleep(0.1)
        assert seen == order, f"once, and in order: {seen}"
        moved = float(subprocess.run(["magick", str(SHOTS / f"{name}-a.png"), str(SHOTS / f"{name}.png"), "-compose", "difference", "-composite", "-format", "%[fx:mean]", "info:"], capture_output=True, text=True).stdout)
        assert moved > 0.005, "the picture moves on by itself"
        assert not n.problems(), n.problems()


def animation_plays_once():
    """A picture's own animation: from its beginning, once, and then the picture itself moves on."""
    animation("up", [], ["red", "green"], "once")


def animation_winds_down():
    """Turned round: from the picture to where the scene began, which then moves on."""
    animation("down", ["-fill", "white", "-draw", "rectangle 600,0 680,720"], ["green", "red"], "down")


def animation_ends_on_something():
    """Where a scene begins with nothing to see, the picture comes back instead."""
    animation("down", [], ["green", "red", "green"], "empty")


def typing_winds_it_up():
    """The first key brings the picture back, loses no key, never slows the unlock, and can be switched off."""
    folder = SHOTS / "wake"
    (folder / "intros").mkdir(parents=True)
    subprocess.run(["magick", "-size", "1280x720", "xc:lime", str(folder / "a.png")], check=True)
    subprocess.run(["magick", "-size", "1280x720", "xc:red", "-fill", "white", "-draw", "rectangle 600,0 680,720", str(folder / "red.png")], check=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-loop", "1", "-t", "2", "-i", str(folder / "red.png"), "-loop", "1", "-t", "2", "-i", str(folder / "a.png"),
                    "-filter_complex", "[0][1]xfade=duration=1:offset=1,fps=24,format=yuv420p", str(folder / "intros/a.mp4")], check=True)
    cache = SHOTS / "wake-cache"
    subprocess.run(["python3", "-I", str(PLUGIN / "clip.py"), "15back", str(folder / "a.png")], env={**os.environ, "XDG_CACHE_HOME": str(cache)}, stdout=subprocess.DEVNULL, check=True)
    own = {"design": "glide", "shade": "none", "motion": "clip", "course": "down", "play": 15, "screenOff": 0}
    def ready(plugin):
        (plugin.parent.parent / "home/.cache").mkdir(exist_ok=True)
        (plugin.parent.parent / "home/.cache/omadusk").symlink_to(cache / "omadusk")
    def color(n, name):
        n.shot(SHOTS / f"{name}.png")
        r, g, b = average(SHOTS / f"{name}.png", "200x200+100+100")
        return "red" if r > 0.6 and g < 0.2 else "green" if g > 0.6 and r < 0.2 else ""
    look = dict(background=folder / "a.png", size="1280x720", patch=ready)
    with Nest(settings={"everywhere": own}, **look) as n, Nest(settings={"everywhere": {**own, "wake": False}}, **look) as off:
        for one in (n, off):
            time.sleep(1)
            one.lock()
        assert color(n, "wake-a") == "green"
        for one in (n, off):
            one.wait(lambda: color(one, "wake-b") == "red", "the end of the scene", 25)
        time.sleep(2)
        for one in (n, off):
            one.type("x", enter=False)
        n.wait(lambda: color(n, "wake-c") == "green", "the picture to come back", 8)
        assert color(off, "wake-d") == "red", "switched off, it stays"
        time.sleep(3)
        assert color(n, "wake-e") == "green", "and stays"
        for one in (n, off):
            one.cmd("wtype", "-k", "BackSpace")
            unlocks(one)
        # Again, with the whole password at once while it winds down.
        n.lock()
        time.sleep(9)
        start = time.time()
        unlocks(n)
        assert time.time() - start < 4, "it must not slow the unlock"
        assert not n.problems() and not off.problems(), n.problems() + off.problems()


def sign_in_code_is_stock():
    """Only two files touch the password, and both are Omarchy's: Service.qml, which
    checks it, plus a few lines that load the look, and LockView.qml, which has the
    field, with its place, size, colors and font changed."""
    old, new = ((d / "Service.qml").read_text().splitlines() for d in (SHELL / "plugins/lock", PLUGIN))
    changes = [l for l in difflib.ndiff(old, new) if l[0] in "+-"]
    assert [l[2:] for l in changes if l[0] == "-"] == [
        "  readonly property var backgroundService: {",   # Omarchy lets no plugin have this one
        "    var _ = root.shell ? root.shell.services : null",
        '    return root.shell ? root.shell.serviceFor("omarchy.background") : null',
        "  }",
        "    readonly property int idleMs: 5000"], changes
    added = "\n".join(l[2:] for l in changes if l[0] == "+")
    assert len(changes) <= 24, len(changes)
    assert not re.search(r"password[^ ]*[.(:=]|[Pp]am|finishUnlock|sessionLock\b|lockRequested|enteredPassword|pendingPassword", added), added
    for name in ("FingerprintModel.js", "poster.sh"):
        assert (SHELL / "plugins/lock" / name).read_bytes() == (PLUGIN / name).read_bytes(), name

    old, new = ((d / "LockView.qml").read_text() for d in (SHELL / "plugins/lock", PLUGIN))
    # What takes the typing and hands it over is Omarchy's, word for word.
    for first, last in (("  signal submitPassword(", "  // Measures the masked password"), ("        onTextChanged: {", "      Text {\n")):
        part = old[old.index(first):old.index(last, old.index(first))]
        assert part.count("\n") > 20 and new.count(part) == 1, first
    added = [l[2:].strip() for l in difflib.ndiff(old.splitlines(), new.splitlines()) if l[0] == "+"]
    assert len(added) <= 75, len(added)
    # Of what is typed, the changed lines use the length and the mark that hides it.
    text = "\n".join(l for l in added if not l.startswith("//"))
    for known in ("typed: passwordInput.text.length", "text: passwordInput.passwordCharacter.repeat(passwordInput.text.length)"):
        assert text.count(known) == 1, known
        text = text.replace(known, "")
    assert not re.search(r"passwordInput|passwordText|submitted|submitPassword|\btext\b(?!\.length|:|Format)(?<!lock\.text)|echoMode|Connections|function", text), text


def look_never_gets_the_password_or_the_network():
    """No other file can name what is typed, look for the field, or reach the network."""
    drawn = [p for p in PLUGIN.rglob("*") if p.suffix in (".qml", ".js", ".py", ".sh") and p.name not in ("Service.qml", "LockView.qml") and not {"dev", "docs"} & set(p.relative_to(PLUGIN).parts)]
    assert len(drawn) >= 10
    for p in drawn:
        text = p.read_text()
        if p.name == "Settings.qml":  # the test of the look, where any text will do, keeps only dots
            text, dots = re.subn(r'onPasswordTextEdited: function\(typed\) \{ passwordText = "\\u25CF"\.repeat\(typed\.length\);', "", text)
            text, blank = re.subn(r'\bpasswordText = ""', "", text)
            text, given = re.subn(r"onSubmitPassword: \{", "", text)
            assert (dots, blank, given) == (1, 3, 1), (dots, blank, given)
        assert not re.search(r"passwordText|PasswordText|passwordInput|enteredPassword|pendingPassword|[sS]ubmitPassword|echoMode|PamContext|Services\.Pam", text), p
        assert not re.search(r"XMLHttpRequest|WebSocket|urllib|requests|QtNetwork|\bcurl\b|\bwget\b", text), p
        assert p.name == "more-looks.sh" or "setup" in p.name or not re.search(r"https?://", text), p
    assert "LockView" not in re.sub(r"//.*", "", (PLUGIN / "Saver.qml").read_text()), "the screensaver has no password field"
    for name in drawn:
        if name.suffix == ".qml":
            for block in re.findall(r"\bText \{(.{0,160})", name.read_text(), re.S):
                assert "PlainText" in block, name


def slowing_a_clip_leaves_memory():
    """Drawing frames takes gigabytes: never more than half of what is free, and none when there is little."""
    code = (PLUGIN / "clip.py").read_text().replace("\nmain()\n", "\n")
    clip = {}
    exec(compile(code, "clip.py", "exec"), clip)
    for free in (0.5, 2, 3, 4, 8, 16, 32, 64):
        for cores in (1, 4, 20):
            width, parts = clip["plan"](free, cores)
            assert parts <= 6 and (not parts or parts * clip["PART"][width] <= free / 2), (free, cores, width, parts)
    assert clip["plan"](2, 8) == (0, 0) and clip["plan"](4, 8)[0] == 1920 and clip["plan"](32, 20)[0] == 2560
    assert 0.1 < clip["free_memory"]() < 5000


def update_check():
    """Unchanged, changed, and broken Omarchy files: quiet, a note, back to stock."""
    with tempfile.TemporaryDirectory() as folder:
        d = Path(folder)
        (d / "bin").mkdir()
        for name in ("omarchy-notification-send", "omarchy-plugin-disable"):
            (d / "bin" / name).write_text(f'#!/bin/bash\necho "{name} $*" >> "{d}/said"\n')
            (d / "bin" / name).chmod(0o755)
        shutil.copytree(os.environ.get("OMARCHY_PATH", "/usr/share/omarchy") + "/shell", d / "omarchy/shell")
        env = {**os.environ, "OMARCHY_PATH": str(d / "omarchy"), "PATH": f"{d}/bin:" + os.environ["PATH"], "XDG_RUNTIME_DIR": folder, "HOME": folder}
        config = d / ".config/omarchy/shell.json"
        config.parent.mkdir(parents=True)
        config.write_text('{"plugins":[{"id":"io.github.calavan.omadusk"}]}')
        def go():
            (d / "said").write_text("")
            r = subprocess.run([str(PLUGIN / "check-update.sh")], env=env, capture_output=True, text=True, timeout=40)
            return (d / "said").read_text(), r.stdout + r.stderr
        said, out = go()
        assert said == "" and "no changes" in out and "Could not" not in out, (said, out)
        with open(d / "omarchy/shell/plugins/lock/Service.qml", "a") as f:
            f.write("// new\n")
        said, out = go()
        assert "changed its lock screen" in said and "disable" not in said, (said, out)
        config.write_text('{"plugins":[]}')
        said, out = go()
        assert said == "" and "own is in use" in out, (said, out)
        config.write_text('{"plugins":[{"id":"io.github.calavan.omadusk"}]}')
        (d / "omarchy/shell/Ui/BackgroundMedia.qml").write_text("import QtQuick\nItem {}\n")
        said, out = go()
        assert "omarchy-plugin-disable io.github.calavan.omadusk" in said and "critical" in said, (said, out)


def stock_copy_matches_its_checksums():
    r = subprocess.run(["sha256sum", "--check", "--quiet", str(PLUGIN / "stock.sha256")], cwd=SHELL / "plugins/lock", capture_output=True, text=True)
    assert r.returncode == 0, r.stdout


def model():
    r = subprocess.run(["node", "--test", str(ROOT / "tests/model.test.mjs")], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout[-3000:]


def valid_plugin():
    r = subprocess.run(["omarchy", "plugin", "validate", str(PLUGIN)], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def average(shot, where="200x200+1500+300"):
    out = subprocess.run(["magick", str(shot), "-crop", where, "-resize", "1x1!", "-format", "%[fx:r] %[fx:g] %[fx:b]", "info:"],
                         capture_output=True, text=True).stdout
    return tuple(map(float, out.split()))


def theme_animation():
    """A still wallpaper with an intro locks as it is, plays the intro, and ends as it was."""
    folder = Path(tempfile.mkdtemp(prefix="dusk-theme-"))
    (folder / "intros").mkdir()
    for name in ("still.png", "alone.png"):
        subprocess.run(["magick", "-size", "640x360", "xc:lime", str(folder / name)], check=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", "color=red:size=640x360:rate=24:duration=1", "-f", "lavfi", "-i",
                    "color=lime:size=640x360:rate=24:duration=1", "-filter_complex", "[0][1]concat=n=2:v=1", "-pix_fmt", "yuv420p",
                    str(folder / "intros/still.mp4")], check=True)
    look = {"design": "hush", "dim": 0, "blur": 0, "video": True, "play": 15, "screenOff": 60}
    try:
        with Nest(settings={"everywhere": look}, background=folder / "still.png") as n, \
                Nest(settings={"everywhere": look}, background=folder / "alone.png") as alone:
            made = lambda: [p for p in (n.home / ".cache/omadusk").glob("*.mp4") if "-rough-" not in p.name]
            n.wait(made, "the animation, made before locking", 60)
            n.lock()
            alone.lock()
            seen = []
            for i in range(27):
                n.shot(SHOTS / f"theme-{i}.png")
                r, g, b = average(SHOTS / f"theme-{i}.png")
                seen.append("still" if g > 0.7 and r < 0.3 else "start" if r > 0.7 and g < 0.3 else "between")
                time.sleep(0.4)
            assert seen[0] == "still" and "start" in seen and "still" in seen[seen.index("start"):], seen
            length = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(made()[0])],
                                          capture_output=True, text=True).stdout)
            assert 16 < length < 18, length  # 15 seconds, and a moment on its last frame
            alone.shot(SHOTS / "alone.png")
            assert average(SHOTS / "alone.png")[1] > 0.7
            assert not list((alone.home / ".cache/omadusk").glob("*.mp4"))
            unlocks(n)
            unlocks(alone)
            assert len(made()) == 1 and not list((n.home / ".cache/omadusk").glob("*.part"))
    finally:
        shutil.rmtree(folder)


def drifting_picture():
    """A picture without an animation starts exactly in place, then moves."""
    look = {"layout": "minimal", "blur": 0, "dim": 0, "video": True, "quotes": "off", "clock": "off", "date": "off", "weather": False}
    folder = SHELL.parent / "themes/gruvbox/backgrounds"
    plain = next(p for p in sorted(folder.glob("*.*")) if not any((folder / k / (p.stem + ".mp4")).exists() for k in ("intros", "loops")))
    with Nest(settings={"everywhere": look}, theme="gruvbox", background=plain) as moving, Nest(settings={"everywhere": {**look, "video": False}}, theme="gruvbox", background=plain) as still:
        for n in (moving, still):
            n.lock()
        time.sleep(2.2)
        for n, name in ((moving, "drift"), (still, "no-drift")):
            n.shot(SHOTS / f"{name}.png")
            unlocks(n)
    assert same(SHOTS / "drift.png", SHOTS / "no-drift.png") > 5000


def effect(name):
    def test():
        look = {"design": "hush", "blur": 0, "effect": name, "screenOff": 60}
        with Nest(settings={"everywhere": look}, size="1720x720", theme=os.environ.get("EFFECT_THEME")) as n:
            n.lock()
            time.sleep(2)
            n.shot(SHOTS / f"effect-{name}.png")
            time.sleep(0.6)
            n.shot(SHOTS / "after-{name}.png".format(name=name))
            assert same(SHOTS / f"effect-{name}.png", SHOTS / f"after-{name}.png") > 200, "it should move"
            unlocks(n, wrong=False)
    test.__name__ = f"effect_{name}"
    return test


def typing(name):
    def test():
        with Nest(settings={"everywhere": {"layout": "dock", "typing": name, "screenOff": 60}}, size="1720x720") as n:
            n.lock()
            time.sleep(1)
            n.shot(SHOTS / f"{name}-before.png")
            keys = subprocess.Popen(["wtype", "-s", "250", "-d", "150", "abcdefgh"], env=n.env)
            crop = lambda s: [subprocess.run(["magick", str(SHOTS / f"{name}-{s}.png"), "-crop", "1720x600+0+0", str(SHOTS / f"{name}-{s}-c.png")]), SHOTS / f"{name}-{s}-c.png"][1]
            shots = 0
            while keys.poll() is None and shots < 40:   # for as long as someone types
                n.shot(SHOTS / f"{name}-typing{shots}.png")
                shots += 1
            keys.wait()
            assert max(same(crop("before"), crop(f"typing{i}")) for i in range(shots)) > 60, "typing should show"   # above the field, where chance decides how many fly; at rest it is 0
            time.sleep(1.6)
            n.shot(SHOTS / f"{name}-after.png")
            assert same(crop("before"), crop("after")) < 20, "and be gone after"
            n.cmd("wtype", *["-k", "BackSpace"] * 8)
            unlocks(n)
    test.__name__ = f"typing_{name}"
    return test


def unlocking(name):
    """The animation plays after the lock is gone, lets keys through, and leaves nothing."""
    def test():
        with Nest(settings={"everywhere": {"unlock": name, "screenOff": 60}}, size="1720x720") as n, \
                Nest(settings={"everywhere": {"screenOff": 60}}, size="1720x720") as plain:
            tree = lambda m: m.cmd("swaymsg", "-t", "get_outputs").stdout.count("omadusk-unlock")
            n.shot(SHOTS / f"desk-{name}.png")
            for again in range(2):
                took = []
                for m in (n, plain):
                    m.lock()
                    time.sleep(1.5)
                    start = time.time()
                    m.type(PASSWORD)
                    m.wait(lambda: not m.status()["locked"], "the unlock")
                    took.append(time.time() - start)
                    if m is n:
                        m.shot(SHOTS / f"unlock-{name}.png")
                        assert same(SHOTS / f"desk-{name}.png", SHOTS / f"unlock-{name}.png") > 1000, "it should show"
                assert took[0] < took[1] + 0.3, ("it must not slow the unlock", took)
                time.sleep(1.6)
                n.shot(SHOTS / f"cleared-{name}.png")
                assert same(SHOTS / f"desk-{name}.png", SHOTS / f"cleared-{name}.png") < 5 and not tree(n)
            # Opened again before the animation was ready: simply no animation.
            n.lock()
            n.type(PASSWORD)
            n.wait(lambda: not n.status()["locked"], "a quick unlock")
            time.sleep(1.6)
            n.shot(SHOTS / f"cleared-{name}.png")
            assert same(SHOTS / f"desk-{name}.png", SHOTS / f"cleared-{name}.png") < 5
            assert not n.problems(), n.problems()
    test.__name__ = f"unlocking_{name}"
    return test


def saver_nest(**look):
    n = Nest(settings={"everywhere": {"saver": True, "effect": "stars", **look}}, size="1720x720")
    target = n.home / ".config/omarchy/plugins/io.github.calavan.omadusk"
    target.parent.mkdir(parents=True)
    target.symlink_to(n.plugin)
    n.launcher = str(n.plugin / "saver/bin/omarchy-launch-screensaver")
    n.desk = SHOTS / f"{n.dir.name}-desk.png"
    n.shot(n.desk)
    n.showing = lambda: (n.shot(SHOTS / f"{n.dir.name}.png"), same(n.desk, SHOTS / f"{n.dir.name}.png") > 5000)[1]
    return n


def children(pid):
    out = subprocess.run(["pgrep", "-P", str(pid)], capture_output=True, text=True).stdout.split()
    return [int(p) for p in out] + [c for p in out for c in children(p)]


def screensaver_stops():
    """By a key, by Omarchy's way of stopping its own, and when killed outright."""
    with saver_nest() as n:
        for how in ("key", "omarchy", "killed"):
            saver = subprocess.Popen([n.launcher, "force"], env=n.env, stdout=n.log, stderr=n.log)
            n.wait(n.showing, "the screensaver")
            time.sleep(1)
            assert saver.poll() is None and n.showing(), "it must stay until dismissed"
            again = subprocess.run([n.launcher, "force"], env=n.env, timeout=5)
            assert again.returncode == 0, "a second start does nothing"
            inside = children(saver.pid)
            # What omarchy-system-lock and the idle service look for, but only among ours.
            named = [p for p in inside if re.search(r"[/]usr/lib/omarchy-screensaver/omarchy-screensaver", Path(f"/proc/{p}/cmdline").read_text().replace("\0", " "))]
            assert len(named) == 1, named
            if how == "key":
                n.type("a", enter=False)
            else:
                os.kill(named[0], signal.SIGTERM if how == "omarchy" else signal.SIGKILL)
                if how == "killed":
                    # The launcher would now start Omarchy's, which this hidden desktop must not show.
                    saver.kill()
            saver.wait(5)
            n.wait(lambda: not n.showing(), "the desktop to be back", 5)
            time.sleep(0.3)
            assert not [p for p in inside if Path(f"/proc/{p}").exists()], "nothing may be left running"
        assert not n.problems(), n.problems()


def screensaver_gives_way_to_the_lock():
    with saver_nest() as n:
        saver = subprocess.Popen([n.launcher, "force"], env=n.env, stdout=n.log, stderr=n.log)
        n.wait(n.showing, "the screensaver")
        time.sleep(0.5)
        n.lock()
        unlocks(n)
        if saver.poll() is None:
            for p in children(saver.pid):
                os.kill(p, signal.SIGTERM)
        saver.wait(5)


def screensaver_ends_dark():
    """Steadily lit for ten minutes, then black for good, whatever was saved."""
    main = (PLUGIN / "saver/shell.qml").read_text()
    white = SHOTS / "lit.png"
    subprocess.run(["magick", "-size", "640x360", "xc:white", str(white)], check=True)
    def light(own, start, rate, count):
        settings = {"saver": {"kind": "look", "style": "none", "rest": 60, "each": 300, "own": {"blur": 0, "clock": "off", "date": "off", "quotes": "off"}, **own}}
        with Nest(main=main, settings=settings, background=white, size="860x360", env={"OMADUSK_SAVER_RATE": rate, "OMADUSK_SAVER_FROM": start}) as n:
            time.sleep(3)   # it comes out of the dark first
            seen = []
            for _ in range(count):
                n.shot(SHOTS / f"lit-{start}.png")
                seen.append(average(SHOTS / f"lit-{start}.png", "860x360+0+0"))
                time.sleep(0.2)
            assert not n.problems(), n.problems()
            return seen
    assert min(min(c) for c in light({}, "0", "50", 25)) > 0.97
    album = [{"picture": str(white), "tones": ""}] * 3
    for own in ({}, {"album": album}):
        late = light(own, "590", "10", 25)   # over after a second, dark two seconds later
        assert max(max(c) for c in late[5:]) < 0.004, late


def screensaver_launcher_chooses():
    """Ours only where the look asks for it; Omarchy's otherwise, and if ours fails."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        for folder in ("omarchy/bin", "home/.config/omarchy", "home/.local/state/omarchy/current", "home/.local/state/omarchy/toggles", "saver/bin"):
            (d / folder).mkdir(parents=True)
        (d / "saver/bin/omarchy-launch-screensaver").write_bytes((PLUGIN / "saver/bin/omarchy-launch-screensaver").read_bytes())
        scripts = {"omarchy/bin/omarchy-launch-screensaver": '[[ $* != *headless* ]] || exec test "${*: -1}" != gone; echo "stock $*"',
                   "omarchy/bin/omarchy-branding-screensaver": '"$1" force; true', "saver/run.sh": 'echo ours; exit ${SAVER_EXIT:-0}',
                   "omarchy/bin/omarchy-toggle-enabled": '[[ -f "$HOME/.local/state/omarchy/toggles/$1" ]]'}
        for path, body in scripts.items():
            (d / path).write_text("#!/bin/bash\n" + body + "\n")
        for f in d.rglob("*"):
            if f.is_file():
                f.chmod(0o755)
        current = d / "home/.local/state/omarchy/current"
        (current / "theme.name").write_text("nord\n")
        (d / "one.png").touch()
        (current / "background").symlink_to(d / "one.png")
        env = {"HOME": str(d / "home"), "OMARCHY_PATH": str(d / "omarchy"), "PATH": f"{d}/omarchy/bin:/usr/bin"}
        settings = d / "home/.config/omarchy/omadusk.json"
        go = lambda *a, **e: subprocess.run([str(d / "saver/bin/omarchy-launch-screensaver"), *a], env={**env, **e}, capture_output=True, text=True).stdout.split()
        assert go() == ["stock"]
        settings.write_text("{ broken")
        assert go() == ["stock"]
        on, off = {"saver": True}, {"saver": False}
        for table, ours in (({}, False), ({"everywhere": on}, True), ({"everywhere": on, "themes": {"nord": off}}, False),
                            ({"themes": {"nord": on}}, True), ({"themes": {"other": on}}, False),
                            ({"themes": {"nord": off}, "wallpapers": {"nord/one.png": on}}, True)):
            settings.write_text(json.dumps(table))
            assert go() == (["ours"] if ours else ["stock"]), table
        assert go("force") == ["ours"] and go("--effect", "rain") == ["stock", "--effect", "rain"]
        # One choice for everything beats whatever the looks still say.
        looks = {"everywhere": on, "themes": {"nord": on}, "wallpapers": {"nord/one.png": on}}
        for choice, alone, asked in (({"kind": "stock"}, ["stock"], ["stock", "force"]), ({"kind": "none"}, [], ["stock", "force"]),
                                     ({"kind": "look"}, ["ours"], ["ours"]), ({"kind": "odd"}, ["stock"], ["stock", "force"]), ({}, ["stock"], ["stock", "force"]),
                                     ({"kind": "stock", "stockEffect": "rain"}, ["stock", "--effect", "rain"], ["stock", "force", "--effect", "rain"]),
                                     ({"kind": "stock", "stockEffect": "gone"}, ["stock"], ["stock", "force"]),
                                     ({"kind": "stock", "stockEffect": "a;b"}, ["stock"], ["stock", "force"])):
            settings.write_text(json.dumps({**looks, "saver": choice}))
            assert (go(), go("force")) == (alone, asked), (choice, go(), go("force"))
        settings.write_text(json.dumps({**looks, "saver": {"kind": "look"}}))
        assert go("force", OMADUSK_SAVER_STOCK="1") == ["stock", "force"]
        assert go("force", OMADUSK_SAVER_STOCK="1", OMADUSK_SAVER_EFFECT="rain") == ["stock", "force", "--effect", "rain"]
        branding = subprocess.run([str(d / "omarchy/bin/omarchy-branding-screensaver"), str(d / "saver/bin/omarchy-launch-screensaver")],
                                  env=env, capture_output=True, text=True).stdout.split()
        assert branding == ["stock", "force"], "an edited text is shown by Omarchy's own"
        assert go(SAVER_EXIT="1") == ["ours", "stock"]
        (d / "home/.local/state/omarchy/toggles/screensaver-off").touch()
        assert go() == [] and go("force") == ["ours"]


def compiled_effects_match_their_source():
    folder = PLUGIN / "shaders"
    with tempfile.TemporaryDirectory() as d:
        for source in folder.glob("*.frag"):
            subprocess.run(["/usr/lib/qt6/bin/qsb", "--glsl", "100 es,120,150", "--hlsl", "50", "--msl", "12", "-o", f"{d}/new.qsb",
                            str(source)], check=True)
            assert Path(d, "new.qsb").read_bytes() == Path(f"{source}.qsb").read_bytes(), "run compile-effects.sh"


def stays_locked_if_the_shell_dies():
    with Nest(settings={"everywhere": FULL}) as n:
        n.lock()
        time.sleep(0.6)
        n.shell.kill()
        n.shell.wait()
        time.sleep(0.4)
        n.shot(SHOTS / "dead.png")
        colors = subprocess.run(["magick", str(SHOTS / "dead.png"), "-format", "%k", "info:"], capture_output=True, text=True).stdout
        assert int(colors) == 1, "the desktop must stay covered"


def letters_have_clean_edges(plugin=ROOT.parent):
    """White words on plain gray: only grays may appear, never colored fringes."""
    for file in ("Stage", "FlipCard", "Tube", "LetterGrid", "LockClock", "LockView", "Saver"):
        text = (plugin / f"{file}.qml").read_text()
        count = text.count("textFormat: Text.PlainText")
        assert count == text.count("renderTypeQuality: Text.VeryHighRenderTypeQuality") == text.count('style: Text.Raised; styleColor: "transparent"'), f"{file}: words drawn the coarse way"
        assert "CurveRendering" not in text, f"{file}: curves leave steps on slanted lines"
    gray = SHOTS / "gray.png"
    SHOTS.mkdir(parents=True, exist_ok=True)
    subprocess.run(["magick", "-size", "1920x1080", "xc:#606060", str(gray)], check=True)
    white = {"color": "#ffffff"}
    for name in ("magazine", "spoken"):
        looks = {"everywhere": {"design": name, "motion": "still", "screenOff": 0, "accent": "#ffffff", "parts": {k: white for k in ("clock", "date", "greeting", "quote")}}}
        with Nest(plugin=plugin, settings=looks, background=gray) as n:
            n.lock()
            time.sleep(2)
            shot = SHOTS / f"edges-{name}.png"
            n.shot(shot)
            lit = float(subprocess.run(["magick", str(shot), "-colorspace", "gray", "-threshold", "90%", "-format", "%[fx:mean*w*h]", "info:"], capture_output=True, text=True).stdout)
            # Smooth edges run from the picture's color to white. Fringes are redder
            # or bluer than both. The lines and the password box below are left out.
            raw = subprocess.run(["magick", str(shot), "-crop", "1920x640+0+140", "+repage", "-depth", "8", "rgb:-"], capture_output=True, check=True).stdout
            drift = [r - b for r, b in zip(raw[0::3], raw[2::3])]
            plain = sorted(drift)[len(drift) // 2]
            colored = sum(d < min(plain, 0) - 14 or d > max(plain, 0) + 14 for d in drift)
            assert lit > 1500, f"{name}: no words to look at"
            assert colored < 5, f"{name}: {colored} colored pixels around the words"
            assert not n.problems(), n.problems()


# First, and so far from the animations: under heavy load Sway may end a lock whose
# screen changes size, see README.
TESTS = [monitor_sleeps_and_returns, letters_have_clean_edges, stays_locked_if_the_shell_dies, screen_off_delay, video_wallpaper, theme_animation, drifting_picture, compiled_effects_match_their_source,
         *map(effect, ("snow", "fireflies", "embers", "aurora", "fog", "waves", "warp", "bokeh", "storm", "water")),
         typing("ripples"), typing("sparks"), unlocking("fade"), unlocking("lightning"),
         screensaver_stops, screensaver_gives_way_to_the_lock, screensaver_ends_dark, screensaver_launcher_chooses, screensaver_changes_effect,
         screensaver_times_are_guarded, omarchy_effects_are_known, settings_return_to_omarchys_lock, settings_pages_are_separate, saver_picture_of_its_own, screensaver_tours, animation_plays_once, animation_winds_down, animation_ends_on_something, typing_winds_it_up, *map(design, ("cutout", "duo", "glass", "tubes", "glide", "hush", "tiles", "tall", "halo", "horizon", "space", "sunset", "terminal", "planner")), broken_design_shows_stock, *map(layout, ("classic", "big", "side", "minimal", "frame", "dock")),
         broken("Stage.qml", "import QtQuick\nItem { nonsense"), broken("Look.qml", "import QtQuick\nItem { nonsense"),
         damaged_settings, stock_picture, settings_window_saves, sign_in_code_is_stock,
         look_never_gets_the_password_or_the_network, slowing_a_clip_leaves_memory, update_check, stock_copy_matches_its_checksums, model, valid_plugin]


def attempt(test):
    start = time.time()
    try:
        test()
        return test.__name__, None, time.time() - start
    except Exception:
        return test.__name__, traceback.format_exc()[-2500:], time.time() - start


if __name__ == "__main__":
    wanted = [t for t in TESTS if not sys.argv[1:] or any(a in t.__name__ for a in sys.argv[1:])]
    failed = 0
    with ThreadPoolExecutor(5) as pool:
        for name, error, took in pool.map(attempt, wanted):
            print(f"{'ok  ' if not error else 'FAIL'} {name} ({took:.0f}s)")
            if error:
                failed += 1
                print(error)
    for file in ("Stage.qml", "Look.qml"):
        pair = SHOTS / "stock.png", SHOTS / f"broken-{file}.png"
        if all(p.exists() for p in pair):
            pixels = same(*pair)
            print(f"{'ok  ' if pixels < 150 else 'FAIL'} broken {file} looks exactly like stock ({pixels:.0f} pixels differ)")
            failed += pixels >= 150
    print(f"Pictures: {SHOTS}")
    sys.exit(1 if failed else 0)
