#!/usr/bin/env python3
"""Changes themes and wallpapers with Omarchy's own commands, in a home of its
own, while the lock and the app run. Nothing outside that home is touched: the
commands that color other programs are replaced by ones that do nothing."""
import json, os, re, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from journey import Desk, SHOTS, differ
from nest import Nest, PASSWORD, ROOT, SHELL

SET = Path(subprocess.run(["bash", "-c", "command -v omarchy-theme-set"], capture_output=True, text=True).stdout.strip())
REAL = Path.home() / ".config/omarchy/themes"
# What the desktop's shell does when a theme or wallpaper changes.
MAIN = """import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import "lock" as Lock
ShellRoot {
  id: root
  Lock.Service { id: service; objectName: "service" }
  Timer { id: shown; interval: 300; onTriggered: service.refreshBackground() }
  function wear(c, s) { Commons.Color.loadColors(Qt.atob(c)); Commons.Color.loadShell(Qt.atob(s)) }
  IpcHandler {
    target: "shell"
    function applyTheme(c: string, s: string): string { root.wear(c, s); return "ok" }
    function switchBackground(path: string, intro: string): string { return "no" }
    function selectedBackground(): string { return "" }
    function themeIntroBusy(): string { return "no" }
  }
  IpcHandler {
    target: "background"
    function prepare(path: string): void {}
    function themeTransition(old: string, next: string, path: string, c: string, s: string): void { root.wear(c, s); shown.restart() }
    function set(path: string): void { shown.restart() }
  }
}
"""


def stand_ins(nest):
    """Every command the theme change would run on other programs, doing nothing."""
    text = SET.read_text()
    names = {n for block in re.findall(r"_theme_commands=\((.*?)\)", text, re.S) for n in re.findall(r"omarchy-[a-z0-9-]+", block)}
    names |= {"omarchy-hook", "omarchy-theme-bg-cache", "omarchy-theme-set-herdr-machines", "omarchy-restart-hyprctl", "omarchy-notification-send", "owe", "sudo"}
    assert len(names) > 20, names
    for name in names:
        f = nest.dir / "bin" / name
        f.write_text("#!/bin/bash\nexit 1\n" if name in ("owe", "sudo") else "#!/bin/bash\n")
        f.chmod(0o755)
    ask = nest.dir / "bin/omarchy-shell"
    ask.write_text(f'#!/bin/bash\n[[ $1 != -q ]] || shift\nexec quickshell ipc --path "{nest.conf}" call "$@"\n')
    ask.chmod(0o755)
    themes = nest.home / ".config/omarchy/themes"
    themes.mkdir(parents=True, exist_ok=True)
    for p in REAL.iterdir() if REAL.is_dir() else ():
        if p.is_dir():
            (themes / p.name).symlink_to(p)


def set_theme(nest, name):
    r = nest.cmd("omarchy-theme-set", name, stdin=subprocess.DEVNULL)
    now = (nest.home / ".local/state/omarchy/current/theme.name").read_text().strip()
    assert now == name, (name, now, r.stdout[-300:], r.stderr[-300:])


def set_wallpaper(nest, file):
    path = nest.home / ".local/state/omarchy/current/theme/backgrounds" / file
    r = nest.cmd("omarchy-theme-bg-set", str(path))
    assert Path(os.path.realpath(nest.home / ".local/state/omarchy/current/background")) == path, (file, r.stderr)


class Town(Desk):
    def __init__(self, **kw):
        super().__init__(main=MAIN, **kw)
        stand_ins(self)
        self.app.terminate(); self.app.wait(); self.open()


def same(d, name, limit=0.02):
    """What the app's preview shows and what then locks, for the same desktop."""
    d.call("set", "motion", '"still"')
    if time.localtime().tm_sec > 36:   # both in one minute
        time.sleep(61 - time.localtime().tm_sec)
    d.click("try-lock"); d.wait(lambda: d.state()["trying"], "the test"); d.point(5, 5); time.sleep(6.3)
    d.shot(SHOTS / f"{name}-app.png")
    d.type("wrong"); d.wait(lambda: d.state()["shake"] >= 1, "the wrong password look"); d.type("right"); d.wait(lambda: not d.state()["trying"], "the test to end")
    d.lock(); time.sleep(1.5); d.shot(SHOTS / f"{name}-lock.png"); d.type(PASSWORD)
    d.wait(lambda: not d.status()["locked"], "the unlock")
    share = differ(SHOTS / f"{name}-app.png", SHOTS / f"{name}-lock.png")
    assert share < limit, f"{name}: the lock is not what the app shows, {share:.0%} differs"


def follows(d, theme, file):
    """The open app comes to show this theme's colors and this wallpaper."""
    want = (d.home / ".local/state/omarchy/current/theme/colors.toml").read_text()
    accent = re.search(r'^accent\s*=\s*"(#[0-9a-fA-F]{6})"', want, re.M).group(1).lower()
    d.wait(lambda: d.state()["desktop"].endswith("/" + file) and d.state()["picture"].endswith("/" + file) and d.state()["accent"] == accent, f"the app to follow to {theme}, {file}; it has {d.state()}", 6)
    assert not d.state()["changed"], "a change of theme is not a change to the look"


def app_follows_the_desktop():
    looks = {"everywhere": {"design": "tall", "motion": "still", "screenOff": 60}}
    with Town(size="1720x720", window=(1100, 690), theme="omaclaus", looks=looks) as d:
        for theme, first, then in (("nord", None, "1-black-moon.jpg"), ("catppuccin-latte", None, "omarchy.webp"), ("tokyo-night", None, "omarchy.webp")):
            set_theme(d, theme)
            now = Path(os.path.realpath(d.home / ".local/state/omarchy/current/background")).name
            follows(d, theme, now)
            set_wallpaper(d, then)
            follows(d, theme, then)
        # The last two pictures have the same name and path, and are not the same.
        time.sleep(1.5); same(d, "same-name")
        before = d.file.read_text()
        assert json.loads(before) == looks, "nothing is saved by looking"
        d.fine()


def quick_changes_end_right():
    """Many themes in a row; the app and the lock both show the last."""
    with Town(size="1720x720", window=(1100, 690), theme="nord", looks={"everywhere": {"design": "tall", "motion": "still", "screenOff": 60}}) as d:
        for theme in ("gruvbox", "kanagawa", "white", "everforest", "retro-82"):
            set_theme(d, theme)
        set_wallpaper(d, "5-zen-boat.jpg") if (d.home / ".local/state/omarchy/current/theme/backgrounds/5-zen-boat.jpg").exists() else None
        follows(d, "retro-82", Path(os.path.realpath(d.home / ".local/state/omarchy/current/background")).name)
        time.sleep(1); same(d, "last-of-many"); d.fine()


def locked_at_once_after_a_change():
    """The first thing seen is the new picture, and what is on it does not jump."""
    with Town(size="1720x720", theme="nord", looks={"everywhere": {"design": "tall", "motion": "still", "screenOff": 60}}) as d:
        for theme in ("retro-82", "catppuccin-latte"):
            set_theme(d, theme); d.lock()
            shots = []
            for i in range(8):
                shots.append(SHOTS / f"at-once-{theme}-{i}.png"); d.shot(shots[-1])
            time.sleep(2); d.shot(SHOTS / f"at-once-{theme}-end.png")
            # Words may still be on their way, but never somewhere else first.
            for shot in shots:
                share = differ(shot, SHOTS / f"at-once-{theme}-end.png")
                assert share < 0.25, (theme, shot.name, share)
            assert differ(shots[-1], SHOTS / f"at-once-{theme}-end.png") < 0.03, theme
            d.unlock()
        d.fine()


def ready_made_look_keeps_its_own():
    """A look with its own picture stays as it is whatever the desktop does."""
    with Town(size="1720x720", window=(1100, 690), theme="nord", looks={"everywhere": {"design": "tall", "screenOff": 60}}) as d:
        d.wait(lambda: d.call("take", "Ink horse") == "" and d.state()["values"]["picture"], "the look"); d.call("set", "motion", '"still"'); d.use()
        d.lock(); time.sleep(1.5); d.shot(SHOTS / "own-1.png"); d.unlock()
        set_theme(d, "catppuccin-latte"); time.sleep(2.5)
        assert "ink-horse" in d.state()["picture"] and not d.state()["changed"], d.state()
        d.lock(); time.sleep(1.5); d.shot(SHOTS / "own-2.png"); d.unlock()
        assert differ(SHOTS / "own-1.png", SHOTS / "own-2.png") < 0.01
        d.fine()


def share_of(file, color):
    """How much of a picture is this color."""
    r = subprocess.run(["magick", str(file), "-alpha", "off", "-fill", "black", "+opaque", color, "-fill", "white", "-opaque", color, "-format", "%[fx:mean]", "info:"], capture_output=True, text=True, check=True)
    return float(r.stdout)


def palette_follows_the_theme():
    """A color picked from the palette is the new theme's own after a change; a look with its own picture keeps its own."""
    def hue(d, name):
        text = (d.home / ".local/state/omarchy/current/theme/colors.toml").read_text()
        return re.search(rf'^{name}\s*=\s*"(#[0-9a-fA-F]{{6}})"', text, re.M).group(1)
    with Town(size="1720x720", window=(1100, 690), theme="nord", looks={"everywhere": {"design": "tall", "motion": "still", "screenOff": 60}}) as d:
        d.click("tab-color"); d.click("clock-color-green"); d.click("color-yellow"); d.use()
        saved = d.file.read_text()
        assert json.loads(saved)["everywhere"]["accent"] == "yellow" and '"green"' in saved, saved
        for theme in ("nord", "tokyo-night", "gruvbox"):
            if theme != "nord":
                set_theme(d, theme); time.sleep(2)
            d.lock(); time.sleep(1.5); shot = SHOTS / f"palette-{theme}.png"; d.shot(shot); d.unlock()
            for name in ("green", "yellow"):
                assert share_of(shot, hue(d, name)) > 0.005, (theme, name, hue(d, name), share_of(shot, hue(d, name)))
        assert d.file.read_text() == saved and not d.state()["changed"], "a change of theme is not a change to the look"
        same(d, "palette")
        d.wait(lambda: d.call("take", "Ink horse") == "" and d.state()["values"]["picture"], "the look")
        d.call("set", "motion", '"still"'); d.call("part", "date", '{"color": "green"}'); d.use()
        assert len(d.state()["values"]["tones"].split()) == 19, d.state()["values"]["tones"]
        d.lock(); time.sleep(1.5); d.shot(SHOTS / "palette-own-1.png"); d.unlock()
        set_theme(d, "nord"); time.sleep(2.5)
        d.lock(); time.sleep(1.5); d.shot(SHOTS / "palette-own-2.png"); d.unlock()
        assert differ(SHOTS / "palette-own-1.png", SHOTS / "palette-own-2.png") < 0.01
        d.fine()


def clock_leaves_the_subject_free():
    with Town(size="1720x720", window=(1100, 690), theme="jade-horse" if (REAL / "jade-horse").is_dir() else "retro-82", looks={"everywhere": {"design": "tall", "motion": "still", "screenOff": 60}}) as d:
        def spot():
            return json.loads(d.call("piece", "clock"))["area"]["x"]
        folder = d.home / ".local/state/omarchy/current/theme/backgrounds"
        horse = next((p.name for p in folder.iterdir() if "ink-horse" in p.name or "zen-boat" in p.name))
        set_wallpaper(d, horse); follows(d, "it", horse)
        d.wait(lambda: spot() < 400, "the clock to go left")
        time.sleep(0.8); same(d, "turned")
        d.click("tab-text"); d.call("set", "mirror", '"no"'); d.wait(lambda: spot() > 800, "the side chosen by hand")
        d.call("set", "mirror", '"auto"'); d.wait(lambda: spot() < 400, "the calmer side again")
        # Moving one piece leaves the others where they are.
        start = d.piece("clock"); d.click_piece("clock")
        d.call("part", "clock", '{"at": "middle-left", "x": 12, "y": 0}')
        assert d.state()["values"]["mirror"] == "yes" and json.loads(d.call("piece", "date"))["area"]["x"] > 800, d.state()["values"]
        d.fine()


TESTS = [app_follows_the_desktop, quick_changes_end_right, locked_at_once_after_a_change, ready_made_look_keeps_its_own, palette_follows_the_theme, clock_leaves_the_subject_free]


def attempt(test):
    start = time.time()
    try:
        test()
        return test.__name__, None, time.time() - start
    except Exception as e:
        return test.__name__, f"{type(e).__name__}: {str(e)[:2500]}", time.time() - start


if __name__ == "__main__":
    wanted = [t for t in TESTS if len(sys.argv) < 2 or any(a in t.__name__ for a in sys.argv[1:])]
    failed = 0
    with ThreadPoolExecutor(3) as pool:
        for name, error, took in pool.map(attempt, wanted):
            print(("FAIL " if error else "ok   ") + f"{name} ({took:.0f}s)" + (f"\n{error}" if error else ""), flush=True)
            failed += bool(error)
    print("Pictures:", SHOTS)
    sys.exit(failed > 0)
