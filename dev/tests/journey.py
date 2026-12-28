#!/usr/bin/env python3
"""Does what a person does, with a real pointer and keyboard on a hidden desktop:
open the app, click, press Use, lock, and look. The lock must show what the app
showed, from its first frame, and move if it was told to.

    python3 tests/journey.py [words from a test's name]
"""
import json, os, re, signal, subprocess, sys, tempfile, time, traceback
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from nest import Nest, PASSWORD, ROOT, SHELL

SHOTS = Path(tempfile.mkdtemp(prefix="dusk-journey-"))
TEST = """  function find(item: var, name: string): var {
    if (!item) return null
    if (item.objectName === name && item.visible) return item
    var kids = item.children || []
    for (var i = 0; i < kids.length; i++) { var hit = find(kids[i], name); if (hit) return hit }
    return null
  }
  IpcHandler {
    id: test
    target: "test"
    function where(name: string): string {
      var item = root.find(window.contentItem, name)
      if (!item) return ""
      // As far as a turn of the wheel would bring it.
      for (var f = item.parent; f; f = f.parent) if (f.contentY !== undefined && f.contentHeight > f.height) {
        var y = item.mapToItem(f.contentItem, 0, 0).y
        if (y < f.contentY || y + item.height > f.contentY + f.height) f.contentY = Math.max(0, Math.min(f.contentHeight - f.height, y - 40))
        break
      }
      var at = item.mapToItem(null, item.width / 2, item.height / 2)
      return JSON.stringify([at.x, at.y, item.width, item.height])
    }
    function state(): string {
      return JSON.stringify({ ready: root.ready, picked: root.picked, inUse: root.inUse, changed: root.changed, notice: root.lockNotice, trying: root.trying,
        values: root.values, picture: look.picture, pose: look.pose, accent: String(Commons.Color.accent), scope: root.scope, shake: tryView.failedAttempts, desktop: root.wallpaper, piece: lockPage.piece, shelf: lockPage.shelf, mine: root.mine.map(function(m) { return m.name }), before: root.before.length })
    }
    // Where a piece is on the lock, and where that is in the window.
    function piece(name: string): string {
      var view = root.find(window.contentItem, "preview"), h = root.find(window.contentItem, "handles"), a = h.area(name)
      if (!a) return ""
      var at = view.mapToItem(null, a.x + a.w / 2, a.y + a.h / 2)
      return JSON.stringify({ at: [at.x, at.y], area: a, ratio: h.ratio, screen: [view.width, view.height] })
    }
    function theme(name: string): void { root.find(window.contentItem, "themes").value = name }
    // Follows every small picture there is: whether it is still the same one, and
    // was ever without its picture.
    property var watched: []
    property int blanks: 0
    function tiles(): var {
      var out = []
      function walk(item) { if (!item || item.visible === false) return; if (item.stuck !== undefined && item.near) out.push(item); var kids = item.children || []; for (var i = 0; i < kids.length; i++) walk(kids[i]) }
      walk(window.contentItem)
      return out
    }
    function watch(): int { watched = tiles().map(function(t) { return { tile: t, file: t.file } }); blanks = 0; blinks.start(); return watched.filter(function(w) { return w.file !== "" }).length }
    function watchedNow(): string {
      var now = tiles()
      return JSON.stringify({ all: watched.length, same: watched.filter(function(w) { return now.indexOf(w.tile) !== -1 }).length, blanks: blanks, redrawn: watched.filter(function(w) { return now.indexOf(w.tile) !== -1 && w.tile.file !== w.file }).length, waiting: root.shotQueue.length + root.shotBusy.length, unmade: now.filter(function(t) { return !t.made }).length })
    }
    function look(): string { return JSON.stringify({ yours: root.ownPicks.map(function(p) { return p.name }), savers: root.ownSavers.map(function(p) { return p.name }), problems: root.packProblems, saver: root.saver, copied: Quickshell.clipboardText }) }
    function pick(id: string): void { root.pick(id) }
    function take(name: string): void { root.takePick(root.picks.find(function(p) { return p.name === name })) }
    function part(name: string, value: string): void { root.setPart(name, JSON.parse(value)) }
    function pose(): string { return JSON.stringify(look.pose) }
    // Themes whose colors differ when read by the window's own reader, slowly.
    function misread(first: int, last: int): string {
      if (!root.colorReader || root.colorReader === Commons.Color) return "no reader of its own"
      var all = root.catalog.themes.slice(first, last), quick = all.map(root.tonesOf), own = root.colorReader
      root.colorReader = Commons.Color
      var slow = all.map(root.tonesOf)
      root.colorReader = own
      return JSON.stringify([all.length, all.filter(function(t, i) { return quick[i] !== slow[i] || !quick[i] }).map(function(t) { return t.value })])
    }
    // Texts that show their own name, because there is no such text; hidden ones too.
    function nameless(): string {
      var out = []
      function walk(item) {
        if (typeof item.text === "string" && /^(󰄬  )?[a-z][a-zA-Z]*(\\.[a-zA-Z0-9]+)+$/.test(item.text)) out.push(item.text)
        for (var i = 0; i < item.children.length; i++) walk(item.children[i])
      }
      walk(window.contentItem)
      return JSON.stringify(out)
    }
    function saverPicture(): string { return saverLook.picture }
    function areas(): string { return JSON.stringify(root.find(window.contentItem, "preview").scene.areas()) }
    function set(key: string, value: string): void { root.set(key, JSON.parse(value)) }
    function hold(seconds: real): void { look.still(); look.asleep = true; look.most = 1.2; look.time = seconds }
  }
  FrameAnimation { id: blinks; onTriggered: test.watched.forEach(function(w) { if (w.tile && w.file && w.tile.near && !w.tile.file) test.blanks += 1 }) }
  FileDialog {"""


OTHER = next(p for p in sorted((SHELL.parent / "themes/nord/backgrounds").iterdir()) if p.suffix in (".webp", ".jpg", ".png"))


class Desk(Nest):
    """The lock, as the shell runs it, and the app beside it, sharing one home."""
    def __init__(self, looks=None, **kw):
        shell = {"version": 1, "plugins": [{"id": "io.github.calavan.omadusk"}], "idle": {"screensaver": 150, "lock": 300}}
        window = kw.pop("window", None)
        super().__init__(settings=looks or {"version": 1, "everywhere": {"screenOff": 60}, "themes": {}, "wallpapers": {}},
                         files={".config/omarchy/shell.json": json.dumps(shell)}, **kw)
        ask = self.dir / "bin/omarchy-shell"
        ask.write_text(f'#!/bin/bash\nexec quickshell ipc --path "{self.conf}" call "$@"\n')
        ask.chmod(0o755)
        self.window = window   # a floating window of this size, like on a real desktop
        self.appdir = self.dir / "app"
        self.appdir.mkdir()
        for item in SHELL.iterdir():
            if item.name != "shell.qml":
                (self.appdir / item.name).symlink_to(item)
        (self.appdir / "lock").symlink_to(self.plugin)
        text = (self.plugin / "settings/Settings.qml").read_text()
        assert text.count("  FileDialog {") == 1
        if window:
            text = text.replace("implicitWidth: 1360", f"implicitWidth: {window[0]}").replace("implicitHeight: 860", f"implicitHeight: {window[1]}")
        (self.appdir / "shell.qml").write_text(text.replace("  FileDialog {", TEST))
        self.file = self.home / ".config/omarchy/omadusk.json"
        self.size = kw.get("size", "1920x1080").split("x")
        self.mouse = subprocess.Popen(["python3", "-I", str(ROOT / "tests/mouse.py")], env=self.env, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, start_new_session=True)
        self.procs.append(self.mouse)
        assert self.mouse.stdout.readline() == "ready\n"
        self.open()

    def open(self):
        # The same as open.sh sets for the app.
        self.app = self._start(["env", "QSG_DISTANCEFIELD_ANTIALIASING=gray", "quickshell", "--no-color", "--path", str(self.appdir)], self.log)
        self.wait(lambda: self.state()["ready"], "the app", 8)
        if self.window:
            self.cmd("swaymsg", '[title="OmaDusk"] floating enable')
        time.sleep(1.2)

    def call(self, *a):
        return self.cmd("quickshell", "ipc", "--path", str(self.appdir), "call", "test", *a).stdout.strip()

    def state(self):
        return json.loads(self.call("state"))

    def at(self, x, y):
        def nodes(n):
            yield n
            for c in n.get("nodes", []) + n.get("floating_nodes", []):
                yield from nodes(c)
        win = next(n for n in nodes(json.loads(self.cmd("swaymsg", "-t", "get_tree").stdout)) if n.get("name") == "OmaDusk")
        return win["rect"]["x"] + win["window_rect"]["x"] + x, win["rect"]["y"] + win["window_rect"]["y"] + y

    def click(self, name):
        if name.startswith("card-"):
            shelf = "ready" if name[5:] in ("space", "city", "sunset", "horizon", "tubes") else "style"
            if self.state()["shelf"] != shelf:
                self.click("shelf-" + shelf)
        at = self.wait(lambda: json.loads(self.call("where", name)), f"{name} to be on screen", 4)
        self.point(*self.at(at[0], at[1]), "click")
        time.sleep(0.35)
        self.named()

    def piece(self, name):
        return self.wait(lambda: json.loads(self.call("piece", name)), f"the {name} in the preview", 4)

    def click_piece(self, name):
        self.point(*self.at(*self.piece(name)["at"]), "click")
        time.sleep(0.35)

    def drag(self, start, end):
        """From one place in the window to another, held down on the way."""
        a, b = self.at(*start), self.at(*end)
        self.point(*a, "down")
        for i in range(1, 13):
            self.point(a[0] + (b[0] - a[0]) * i / 12, a[1] + (b[1] - a[1]) * i / 12)
            time.sleep(0.02)
        self.point(*b, "up")
        time.sleep(0.4)

    def point(self, x, y, *click):
        self.mouse.stdin.write(" ".join(map(str, (int(x), int(y), *self.size, *click))) + "\n")
        self.mouse.stdin.flush()
        assert self.mouse.stdout.readline() == "done\n"

    def use(self):
        self.click("use-lock")
        self.wait(lambda: "confirmed" in self.state()["notice"], "the lock to confirm", 6)
        assert not self.state()["changed"]

    def unlock(self):
        self.type(PASSWORD)
        self.wait(lambda: not self.status()["locked"], "the unlock")

    def named(self):
        """No button or title shows the name of a text that is missing."""
        if self.app and self.app.poll() is None:
            missing = self.call("nameless")
            assert missing == "[]", missing

    def fine(self):
        assert not self.problems(), self.problems()
        self.named()


def differ(a, b, tone=0.08, small="12.5%"):
    """The share of the screen where two pictures are not alike, from 0 to 1."""
    out = subprocess.run(["magick", str(a), str(b), "-resize", small, "-compose", "difference", "-composite", "-separate", "-evaluate-sequence", "max",
                          "-threshold", f"{tone * 100}%", "-format", "%[fx:mean]", "info:"], capture_output=True, text=True)
    return float(out.stdout)


def settle_still(d):
    d.point(5, 5)


def what_you_see_locks(name, card, picture=None, theme=None):
    """Choose a design and a picture, press Use, lock: the lock is the full-screen test."""
    def test():
        with Desk(size="1720x720", theme="tokyo-night") as d:
            d.click("card-" + card)
            assert d.state()["picked"] == card and d.state()["changed"]
            if picture:
                d.click("shelf-picture")
                if theme:
                    d.call("theme", theme)
                time.sleep(0.6)
                d.click("picture-" + picture)
                assert bool(d.state()["values"]["tones"])
                assert d.state()["values"]["picture"].endswith(picture), d.state()
            # Horizon's hills drift by themselves. Movement has its own test; here every pixel should agree, in one minute.
            d.call("set", "motion", '"still"')
            before = d.file.read_text()
            if time.localtime().tm_sec > 34:
                time.sleep(61 - time.localtime().tm_sec)
            d.click("try-lock")
            d.wait(lambda: d.state()["trying"], "the test")
            settle_still(d)
            time.sleep(6.3)   # until the note has faded
            d.shot(SHOTS / f"{name}-try.png")
            assert d.file.read_text() == before and not d.status()["locked"], "trying neither saves nor locks"
            d.type("wrong one")
            d.wait(lambda: d.state()["shake"] == 1, "the wrong password look")
            d.type("right one")
            d.wait(lambda: not d.state()["trying"], "the test to end")
            d.use()
            d.shot(SHOTS / f"{name}-app.png")
            assert d.state()["inUse"] == card
            d.lock()
            time.sleep(1.8)
            d.shot(SHOTS / f"{name}-lock.png")
            share = differ(SHOTS / f"{name}-try.png", SHOTS / f"{name}-lock.png")
            assert share < (0.03 if card == "horizon" else 0.004), f"the lock is not what the test showed: {share:.0%} differs"
            d.unlock()
            d.fine()
    test.__name__ = f"lock_shows_{name}"
    return test


def first_frame_is_right():
    """No other picture or look flashes by before the chosen one."""
    with Desk(size="1720x720", theme="tokyo-night") as d:
        d.click("card-tall")
        d.click("shelf-picture")
        time.sleep(0.6)
        d.click("picture-3-swirl-buck.webp")
        d.call("set", "motion", '"still"')
        d.use()
        time.sleep(0.8)
        if time.localtime().tm_sec > 50:   # the clock may not tick meanwhile
            time.sleep(61 - time.localtime().tm_sec)
        d.ipc("lock")
        shots = []
        end = time.time() + 2.5
        while time.time() < end:
            f = SHOTS / f"first-{len(shots)}.ppm"
            secure = d.status()["secure"]   # asked first: a lock that starts in between is not blamed
            d.cmd("grim", "-t", "ppm", str(f))
            shots.append((secure, f))
        locked = [f for secure, f in shots if secure]
        assert len(locked) > 8, len(locked)
        early = [round(differ(f, locked[-1], 0.2), 3) for f in locked]
        assert max(early) < 0.01, early
        d.unlock()
        d.fine()


def movement(kind):
    """It moves enough to notice within seconds, smoothly, and shows no edge."""
    def test():
        with Desk(size="1720x720", theme="tokyo-night", looks={"everywhere": {"design": "glide", "motion": kind, "screenOff": 60}}) as d:
            d.lock()
            shots = []
            start = time.time()
            if kind == "still" and time.localtime().tm_sec > 45:   # the clock may not tick meanwhile
                time.sleep(61 - time.localtime().tm_sec)
            start = time.time()
            for i in range(16):
                f = SHOTS / f"{kind}-{i:02}.png"
                d.shot(f)
                shots.append((time.time() - start, f))
                time.sleep(0.45)
            moved = [round(differ(shots[0][1], f), 2) for _, f in shots]
            if kind == "still":
                assert max(moved) == 0, moved
            else:
                assert max(moved[:10]) > 0.15, ("it should show within five seconds", moved)
                steps = [differ(shots[i][1], shots[i + 1][1], 0.2) for i in range(4, 15)]
                # A jump stands out from the steps around it, however much of the picture shows.
                assert max(steps) < 0.2 and all(b < 1.6 * a + 0.01 for a, b in zip(steps, steps[1:])), ("no jumps", steps)
            d.unlock()
            d.fine()
    test.__name__ = f"movement_{kind}"
    return test


def old_looks_never_hide_the_new():
    """Looks an earlier version kept for this theme and wallpaper give way to Always."""
    looks = {"version": 1, "everywhere": {}, "themes": {"tokyo-night": {"layout": "side"}}, "wallpapers": {"tokyo-night/1-winding-road.webp": {"layout": "dock"}}}
    with Desk(size="1720x720", theme="tokyo-night", looks=looks) as d:
        d.click("card-magazine")
        d.click("use-lock")
        d.wait(lambda: d.state()["inUse"] == "magazine", "the choice")
        # Going back brings the looks back, as they were.
        saved = json.loads(d.file.read_text())
        if d.state()["scope"] == "everywhere":
            assert not saved["themes"] and not saved["wallpapers"], saved
        d.click("back-lock")
        d.wait(lambda: json.loads(d.file.read_text())["themes"] == looks["themes"], "the looks before")
        d.fine()


def many_choices_in_a_row():
    """Tall, another theme's picture, a change, Use; again and again, with a lock each time."""
    with Desk(size="1720x720", theme="nord") as d:
        for turn, card in enumerate(("tall", "spoken", "horizon", "neon")):
            d.click("card-" + card)
            if turn == 0: d.click("tab-text"); d.click("deeper")
            d.click("entry-clock")
            d.click("place-top-left")
            d.click("back")
            d.use()
            told = json.loads(d.cmd("omarchy-shell", "omadusk", "showing").stdout)
            assert told["values"] == d.state()["values"] and d.state()["picked"] == card, told
            d.lock()
            time.sleep(0.6)
            d.shot(SHOTS / f"row-{turn}.png")
            d.unlock()
            time.sleep(0.4)
        d.fine()


def changing_every_piece():
    """In a small window beside a wide monitor, as the app opens on a real desktop:
    click pieces in the picture, drag, resize, switch, undo, keep, use, lock."""
    looks = {"everywhere": {"design": "tall", "pace": "slow", "screenOff": 60, "effect": "snow"}}
    with Desk(size="3440x1440", window=(1100, 760), theme="tokyo-night", looks=looks) as d:
        d.shot(SHOTS / "ui-open.png")
        # Clicking a piece opens its options, and only looking changes nothing.
        for name in ("clock", "date", "greeting", "box"):
            d.click_piece(name)
            assert d.state()["piece"] == name and not d.state()["changed"], (name, d.state()["piece"])
        d.shot(SHOTS / "ui-box.png")
        # Dragging moves it under the pointer, in one step.
        d.call("set", "motion", '"still"')
        was, steps = d.piece("clock"), d.state()["before"]
        x, y = was["at"]
        d.drag((x, y), (x - 150, y))
        now = d.piece("clock")
        assert abs(now["at"][0] - (x - 150)) < 8 and abs(now["at"][1] - y) < 8, (was["at"], now["at"])
        assert d.state()["before"] == steps + 1, "one drag is one step"
        # Pulling the corner makes it larger or smaller.
        at = json.loads(d.call("where", "corner"))
        d.drag(at[:2], (at[0] - 60, at[1] - 60))
        small = d.piece("clock")
        assert small["area"]["h"] < 0.9 * now["area"]["h"], (small, now)
        d.shot(SHOTS / "ui-moved.png")
        d.click("undo"); d.click("undo")
        back = d.piece("clock")
        assert back["area"] == was["area"], (back, was)
        d.click("redo"); d.click("redo")
        assert d.piece("clock")["area"] == small["area"]
        # Extras come in without covering what is there, and go again.
        d.click("back"); d.click("tab-text"); d.click("deeper")
        for name in ("weather", "message", "calendar", "photo"):
            d.click("switch-" + name)
        a = [d.piece(n)["area"] for n in ("message", "calendar", "photo", "greeting", "box")]
        for i, p in enumerate(a):
            for q in a[i + 1:]:
                assert not (p["x"] < q["x"] + q["w"] and q["x"] < p["x"] + p["w"] and p["y"] < q["y"] + q["h"] and q["y"] < p["y"] + p["h"]), (p, q)
        d.shot(SHOTS / "ui-extras.png")
        d.click("switch-calendar")
        assert d.call("piece", "calendar") == ""
        # Another design keeps the snow and the picture; coming back finds the work as it was.
        parts = d.state()["values"]["parts"]
        d.click("card-glass")
        assert d.state()["values"]["effect"] == "none" and "clock" not in d.state()["values"]["parts"]
        d.click("card-tall")
        assert d.state()["values"]["parts"] == parts
        # Kept under a name, thrown away, and taken again.
        d.click("shelf-mine"); d.click("naming"); d.type("Winter", enter=True)
        d.wait(lambda: d.state()["mine"] == ["Winter"], "the kept look")
        d.click("undo-lock")
        assert not d.state()["changed"] and not d.state()["values"]["parts"]
        d.click("mine-Winter")
        assert d.state()["values"]["parts"] == parts
        d.shot(SHOTS / "ui-mine.png")
        d.use()
        told = json.loads(d.cmd("omarchy-shell", "omadusk", "showing").stdout)["values"]
        assert told["parts"] == parts and told["effect"] == "snow"
        d.lock(); time.sleep(1.5); d.shot(SHOTS / "ui-lock.png"); d.unlock()
        d.fine()


def moods_change_only_the_feel():
    looks = {"everywhere": {"design": "tall", "pace": "slow", "screenOff": 60, "effect": "snow", "parts": {"clock": {"scale": 0.8}}}}
    with Desk(size="3440x1440", window=(1100, 760), theme="tokyo-night", looks=looks) as d:
        was = d.state()["values"]
        for name, effect in (("mono", "none"), ("dream", "fog"), ("midnight", "fireflies"), ("vivid", "none"), ("clean", "none"), ("winter", "snow")):
            d.click("mood-" + name)
            now = d.state()["values"]
            assert now["effect"] == effect and now["parts"] == was["parts"], (name, now)
            assert {k for k in now if now[k] != was[k]} <= {"effect", "vivid", "contrast", "tint", "vignette"}, (name, now)
        for _ in range(6): d.click("undo")
        assert d.state()["values"] == was
        # Omarchy's own is always one press away, whichever designs are shown.
        d.click("plain-lock")
        assert d.state()["picked"] == "stock"
        d.click("card-cutout")
        assert d.state()["picked"] == "cutout" and d.state()["values"]["effect"] == "none", "each design as it was drawn"
        d.fine()


def fonts_are_chosen_by_eye():
    """The Font tab: one press changes the clock's face, and the lock takes it."""
    with Desk() as d:
        d.click("card-hush"); d.click("tab-font")
        for face in ("didone", "wide"):
            d.click("font-" + face)
            assert d.state()["values"]["parts"]["clock"]["font"] == "@" + face, d.state()
        d.use()
        # The dot board has no font, so there is no tab for one.
        d.call("part", "clock", '{"style": "dots"}')
        d.wait(lambda: d.call("where", "tab-font") == "", "the tab to go", 3)
        d.fine()


def opens_quickly():
    """Every theme's colors are read without redrawing the window, and read right."""
    with Desk(size="1720x720") as d:
        # The dock and the title bar find the icon by this name, which is the menu entry's.
        assert '"app_id": "omadusk"' in d.cmd("swaymsg", "-t", "get_tree").stdout
        accent = d.state()["accent"]
        # A few at a time: the window's own way takes long, which is why it is not used.
        for first in range(0, 12, 2):
            many, wrong = json.loads(d.call("misread", str(first), str(first + 2)))
            assert many == 2 and not wrong, (many, wrong)
        assert d.state()["accent"] == accent
        d.fine()


def ready_made_looks():
    """One press: picture, colors, design and a clock on its spot, the same when locked."""
    with Desk(size="3440x1440", window=(1100, 760), theme="gruvbox") as d:
        was = d.state()["values"]
        d.click("pick-Eclipse")
        v = d.state()["values"]
        assert v["picture"].endswith("1-black-moon.jpg") and v["tones"] and v["parts"]["clock"]["pin"] and v["screenOff"] == was["screenOff"], v
        # The clock is in the middle of the moon, wherever the picture has moved to.
        for seconds in (0, 25, 60):
            d.call("hold", str(seconds)); time.sleep(0.4)
            p = d.piece("clock")["area"]
            pose = json.loads(d.call("pose"))
            moon = ((0.0 + 0.5 - 0.5) * pose["zoom"] + 0.5 + (pose["zoom"] - 1) / 2 * pose["x"]) * 3440
            assert abs(p["x"] + p["w"] / 2 - moon) < 12, (seconds, p, pose, moon)
        # Every clock offered fits: on the screen, and clear of the date and the box.
        d.click("card-cutout"); d.click("card-neon"); d.click_piece("clock")
        for style in json.loads(re.search(r'clock: (\["digital", "stacked".*?\])', (ROOT.parent / "LookModel.js").read_text()).group(1)):
            d.click("clock-style-" + style)
            a = {x["part"]: x for x in json.loads(d.call("areas"))}
            c, b = a["clock"], a["box"]
            assert c["x"] >= 0 and c["y"] >= 0 and c["x"] + c["w"] <= 3441 and c["y"] + c["h"] <= 1441, (style, c)
            if style != "cutout": assert c["y"] + c["h"] <= b["y"] + 12, (style, c, b)
        # The color of small digits never becomes that of the whole Cutout sheet.
        d.call("part", "clock", json.dumps({"style": "digital", "color": "#c4f29b"}))
        assert d.state()["values"]["parts"]["clock"]["color"] == "#c4f29b"
        d.click("clock-style-cutout")
        assert "color" not in d.state()["values"]["parts"]["clock"], d.state()["values"]["parts"]
        d.click("shelf-ready"); d.click("pick-Eclipse"); d.use(); d.lock(); time.sleep(1.5); d.shot(SHOTS / "eclipse.png"); d.unlock()
        d.fine()


def every_design_and_option_draws():
    """Each design, clock, password box and background, in turn, without a complaint."""
    with Desk(size="1720x720", theme="tokyo-night") as d:
        text = (ROOT.parent / "LookModel.js").read_text()
        def values(pattern):
            return json.loads(re.search(pattern, text).group(1))
        for design in re.findall(r'\{ id: "([a-z]+)", name', (ROOT.parent / "Designs.js").read_text()):
            d.call("pick", design)
            areas = json.loads(d.call("areas"))
            assert any(a["part"] == "box" for a in areas) and len(areas) > 1, design
            for a in areas:
                assert a["part"] == "cards" or (a["x"] >= -1 and a["y"] >= -1 and a["x"] + a["w"] <= 1721 and a["y"] + a["h"] <= 721), (design, a)
        for style in values(r'clock: merge.*?style: \{ values: (\[.*?\])'):
            d.call("part", "clock", json.dumps({"style": style, "seconds": True}))
            assert d.piece("clock")["area"]["w"] > 20, style
        for style in values(r'box: merge.*?style: \{ values: (\[.*?\])'):
            d.call("part", "box", json.dumps({"style": style, "mark": "*", "words": "Hello"}))
        for scene in values(r'scene: \{ values: (\[.*?\])'):
            d.call("set", "scene", json.dumps(scene))
            time.sleep(0.1)
        time.sleep(0.5)
        d.fine()


def reopened_app_shows_what_is_in_use():
    with Desk(size="1720x720", theme="nord") as d:
        d.click("card-tubes")
        d.use()
        d.app.terminate()
        d.app.wait()
        d.open()
        s = d.state()
        assert (s["picked"], s["inUse"], s["changed"]) == ("tubes", "tubes", False), s
        d.click("card-city")
        d.click("undo-lock")
        assert not d.state()["changed"] and d.state()["picked"] == "tubes"
        d.fine()


def missing_picture_falls_back():
    looks = {"everywhere": {"design": "tall", "picture": "/nowhere/gone.webp", "screenOff": 60, "motion": "pan"}}
    with Desk(size="1720x720", theme="nord", looks=looks) as d:
        d.wait(lambda: json.loads(d.cmd("omarchy-shell", "omadusk", "showing").stdout)["picture"].find("gone") < 0, "the desktop's picture")
        d.lock()
        time.sleep(1)
        d.shot(SHOTS / "missing.png")
        d.unlock()


def screensaver_gallery():
    """What is picked on the screensaver's page is what comes on, and every step can be taken back."""
    old = {"kind": "look", "style": "none", "rest": 30, "own": {"clock": "off", "date": "off", "quotes": "off", "effect": "snow", "blur": 45}}
    with Desk(looks={"version": 1, "everywhere": {"design": "tall"}, "themes": {}, "wallpapers": {}, "saver": old}) as d:
        saved = lambda: json.loads(d.file.read_text())
        def use():
            d.click("use-saver")
            time.sleep(0.5)
            return saved()["saver"]
        d.click("tab-saver")
        time.sleep(1)
        assert saved()["saver"] == old, "looking changes nothing"
        # A tour brings its pictures and its colors; how the screen rests stays.
        d.click("saver-tour-painted")
        s = use()
        assert s["id"] == "tour-painted" and len(s["album"]) > 2 and all(Path(p["picture"]).exists() and p["tones"] for p in s["album"]), s
        assert "style" not in s and s["own"].get("effect", "none") == "none" and not s["own"].get("blur"), s
        # Its pictures are shown in order. Press one to see it, or leave one out.
        d.click("tour-2")
        d.wait(lambda: d.call("saverPicture") == s["album"][2]["picture"], "the third picture", 5)
        at = json.loads(d.call("where", "tour-1")); d.point(*d.at(at[0], at[1])); time.sleep(0.4)
        d.click("tour-drop-1")
        left = use()
        assert left["album"] == s["album"][:1] + s["album"][2:], left["album"]
        d.click("saver-shelf-style"); d.click("saver-duo")
        assert use()["album"] == left["album"], "a style keeps the pictures"
        # A drawn scene has no pictures, so none are listed.
        d.click("saver-shelf-ready"); d.click("saver-planet")
        assert use()["album"] == [] and d.call("where", "tour-0") == ""
        d.click("undo")
        # Back to the desktop's own picture, then one of the designs over it.
        d.click("saver-shelf-picture")
        d.click("saver-picture-desktop")
        d.click("saver-shelf-style")
        d.click("saver-glass")
        d.click("saver-tab-effect"); d.click("saver-effect-fog"); d.click("undo")
        d.click("saver-tab-text"); d.click("saver-date"); d.click("undo"); d.click("redo")
        s = use()
        assert s["album"] == [] and not s["own"].get("picture") and s["own"]["parts"]["date"]["show"] is False and s["own"]["design"] == "glass" and s["own"].get("effect", "none") == "none", s
        # Kept under a name, left, and taken again.
        d.click("saver-shelf-mine"); d.click("saver-keep")
        d.click("saver-none")
        assert use()["kind"] == "none"
        d.click("saver-mine-Liquid glass 1")
        again = use()
        assert again == s, (s, again)
        assert saved()["everywhere"] == {"design": "tall"}, "the lock is left alone"
        # The program that runs shows the same as the preview, both held still.
        d.click("saver-own"); d.click("saver-tab-movement"); d.click("saver-motion-still"); use()
        d.point(5, 5)
        for tries in range(3):
            minute = time.strftime("%H:%M")
            time.sleep(1.5)
            d.shot(SHOTS / "saver-app.png")
            x, y, w, h = json.loads(d.call("where", "saver-preview"))
            left, top = d.at(x - w / 2, y - h / 2)
            conf = d.dir / f"saver{tries}"
            conf.mkdir()
            for item in d.appdir.iterdir():
                if item.name != "shell.qml":
                    (conf / item.name).symlink_to(item)
            (conf / "shell.qml").write_text((d.plugin / "saver/shell.qml").read_text())
            runs = d._start(["quickshell", "--no-color", "--path", str(conf)], d.log)
            time.sleep(4)
            d.shot(SHOTS / "saver-real.png")
            os.killpg(runs.pid, signal.SIGTERM)
            runs.wait(5)
            if time.strftime("%H:%M") == minute:
                break
        subprocess.run(["magick", str(SHOTS / "saver-app.png"), "-crop", f"{int(w)}x{int(h)}+{round(left)}+{round(top)}", "+repage", "-resize", "1920x1080!", str(SHOTS / "saver-preview.png")], check=True)
        off = differ(SHOTS / "saver-preview.png", SHOTS / "saver-real.png")
        assert off < 0.03, off
        assert not d.problems(), d.problems()


def new_here():
    """Someone with only Omarchy's themes: told where more looks are, and to turn the screensaver on."""
    def fresh(plugin):
        (plugin / "setup.sh").write_text('echo "setup $*" >>"$HOME/said"; mkdir -p ~/.config/hypr; touch ~/.config/hypr/omadusk-saver.lua\n')
        (plugin.parent.parent / "bin/xdg-open").write_text('#!/bin/bash\necho "open $*" >>"$HOME/said"\n')
        (plugin.parent.parent / "bin/xdg-open").chmod(0o755)
    with Desk(theme="tokyo-night", patch=fresh) as d:
        said = lambda: (d.home / "said").read_text() if (d.home / "said").exists() else ""
        d.shot(SHOTS / "new-lock.png")
        d.click("more-looks")
        d.wait(lambda: "open https://github.com/Calavan/omadusk" in said(), "the page to open")
        d.click("tab-saver"); time.sleep(1)
        assert d.call("where", "saver-tour-golden") == "" and d.call("where", "saver-tour-launch"), "a tour of two pictures is none"
        d.click("saver-tour-light"); time.sleep(0.8)
        d.shot(SHOTS / "new-saver.png")
        d.click("saver-more-looks"); d.wait(lambda: said().count("open") == 2, "the page again")
        assert json.loads(d.call("nameless")) == []
        d.click("saver-setup")
        d.wait(lambda: "setup --screensaver --yes" in said(), "the setup")
        time.sleep(1.2)
        d.shot(SHOTS / "new-done.png")
        assert not d.problems(), d.problems()[:3]


def gallery_stays():
    """Choosing and moving never makes the gallery anew or blanks a picture in it,
    and the next start shows it without drawing anything again."""
    with Desk(size="1720x720", theme="nord") as d:
        now = lambda: json.loads(d.call("watchedNow"))
        def calm():
            time.sleep(0.5)   # a change is followed after a moment's rest
            d.wait(lambda: now()["waiting"] == 0 and now()["unmade"] == 0, "the small pictures", 15)
            return now()
        calm()
        assert int(d.call("watch")) > 8
        d.click("pick-Eclipse"); s = calm()
        assert s["same"] == s["all"] and s["blanks"] == 0, s
        d.call("watch")
        at = d.piece("clock")["at"]; d.drag(at, (at[0] + 60, at[1] + 30)); s = calm()
        # The six moods made way for what can be changed about the clock.
        assert s["same"] >= s["all"] - 6 and s["blanks"] == 0 and s["redrawn"] == 0, s
        d.click("back"); calm()
        d.click("shelf-picture"); d.click("shelf-style"); calm()
        d.call("watch"); d.click("card-tall"); s = calm()
        assert s["same"] == s["all"] and s["blanks"] == 0, s
        d.call("watch"); d.click("tab-font"); d.click("tab-mood"); d.click("use-lock"); s = calm()
        assert s["same"] >= s["all"] - 6 and s["blanks"] == 0, s   # the moods made way for the fonts
        d.click("shelf-ready"); calm()
        d.app.terminate(); d.app.wait(); d.open()
        before = sorted((d.home / ".cache/omadusk/shots").iterdir()); calm()
        assert sorted((d.home / ".cache/omadusk/shots").iterdir()) == before, "drawn again at the next start"
        assert int(d.call("watch")) == now()["all"] > 8
        # One that was damaged is drawn again.
        d.app.terminate(); d.app.wait()
        for f in before: f.write_bytes(b"no picture")
        d.open(); calm()
        assert int(d.call("watch")) == now()["all"]
        bad = [m for m in d.problems() if "shots/" not in m]
        assert not bad, bad


def looks_people_make():
    """Files of one's own and of a theme: offered, used and locked with. Mistakes are told, nothing breaks."""
    pack = (ROOT / "tests/looks-1.json").read_text()
    wrong = {"omadusk": 1, "looks": [{"name": "Good one", "picture": "nord/2-night-hawks.webp", "look": {"design": "tall", "dim": 400}}, {"name": "No picture", "picture": "nord/none.webp"}, {"look": {}}, "x"]}
    def bring(plugin):
        theme = plugin.parent.parent / "home/.config/omarchy/themes/mine"
        (theme / "backgrounds").mkdir(parents=True)
        subprocess.run(["magick", "-size", "1600x900", "gradient:#205080-#e0a060", str(theme / "backgrounds/1-dawn.png")], check=True)
        (theme / "colors.toml").write_text((SHELL.parent / "themes/nord/colors.toml").read_text())
        (theme / "omadusk.json").write_text(json.dumps({"omadusk": 1, "name": "Mine", "looks": [{"name": "Dawn", "picture": "mine/1-dawn.png", "look": {"design": "duo"}}, {"name": "Reaching out", "picture": "/etc/hostname"}]}))
    looks = ".config/omarchy/omadusk-looks/"
    with Desk(size="1720x720", theme="nord", patch=bring) as d:
        told = lambda: json.loads(d.call("look"))
        assert told()["yours"] == ["Dawn"] and len(told()["problems"]) == 1, told()
        (d.home / looks).mkdir(parents=True)
        files = {"a.json": pack, "b.json": json.dumps(wrong), "c.json": "{ not json", "d.json": '{"omadusk": 2, "looks": []}'}
        for name, body in files.items(): (d.home / looks / name).write_text(body)
        d.app.terminate(); d.app.wait(); d.open(); time.sleep(1.5)
        t = told()
        assert t["yours"] == ["Inside the moon", "City rain", "Planet", "Good one", "Dawn"] and t["savers"] == ["Two hawks", "Moon rising", "My planet"], t
        assert len(t["problems"]) == 7, t["problems"]
        d.shot(SHOTS / "own-looks.png")
        d.click("own-City rain")
        v = d.state()["values"]
        assert v["design"] == "duo" and v["effect"] == "rain" and v["tones"] and v["parts"]["date"] == {"show": False} and v["picture"].endswith("0-city-view.webp"), v
        d.use()
        d.click("own-Dawn"); assert d.state()["values"]["picture"].endswith("mine/backgrounds/1-dawn.png")
        d.click("make-looks"); assert "MAKE-LOOKS.md" in told()["copied"]
        d.click("tab-saver"); time.sleep(1)
        for name, many in (("Two hawks", 3), ("Moon rising", 0), ("My planet", 0)):
            id = "saver-own-" + __import__("hashlib").md5((str(d.home / looks / "a.json") + "/" + name).encode()).hexdigest()[:16]
            d.click(id); s = told()["saver"]
            assert len(s["album"]) == many and s["own"]["motion"] == ("clip" if name == "Moon rising" else "pan"), s
        d.shot(SHOTS / "own-savers.png")
        # The files are only read, and what was chosen does not need them.
        for name, body in files.items(): assert (d.home / looks / name).read_text() == body
        # The tool says the same, and draws what the app would.
        tool = lambda *a: subprocess.run(["python3", str(d.plugin / "looks.py"), *a], env=d.env, capture_output=True, text=True)
        out = tool("check", str(d.home / looks / "a.json")); assert out.returncode == 0 and "Everything can be used" in out.stdout, out
        out = tool("check"); assert out.returncode == 1 and "look.dim cannot be 400" in out.stdout and "Traceback" not in out.stderr, out
        out = tool("options", "clock"); assert "scale" in out.stdout, out
        for name, size in (("Inside the moon", "1720x720"), ("Inside the moon", "1080x1920"), ("Two hawks", "1280x800"), ("Dawn", "1280x800")):
            f = SHOTS / f"tool-{name.replace(' ', '-')}-{size}.png"
            out = tool("preview", name, str(f), "--size", size); assert out.returncode == 0, out
            assert subprocess.run(["magick", "identify", "-format", "%wx%h", str(f)], capture_output=True, text=True).stdout == size
        for f in (d.home / looks).iterdir(): f.unlink()
        d.lock(); time.sleep(1.5); d.shot(SHOTS / "own-lock.png"); d.unlock()
        d.fine()


TESTS = [gallery_stays, looks_people_make, new_here, screensaver_gallery, what_you_see_locks("tall", "tall", "3-swirl-buck.webp"), what_you_see_locks("other_theme", "tall", OTHER.name, "nord"), what_you_see_locks("duo", "duo"), what_you_see_locks("horizon", "horizon"),
         what_you_see_locks("side", "side"), what_you_see_locks("cutout", "cutout"), what_you_see_locks("glass", "glass"), moods_change_only_the_feel, first_frame_is_right, movement("pan"), movement("zoom"), movement("still"),
         changing_every_piece, fonts_are_chosen_by_eye, opens_quickly, ready_made_looks, every_design_and_option_draws, old_looks_never_hide_the_new, many_choices_in_a_row, reopened_app_shows_what_is_in_use, missing_picture_falls_back]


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
            failed += bool(error)
            if error:
                print(error)
    print(f"Pictures: {SHOTS}")
    sys.exit(1 if failed else 0)
