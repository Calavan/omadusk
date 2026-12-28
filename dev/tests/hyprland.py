#!/usr/bin/env python3
"""The real thing, hidden: Hyprland and the full Omarchy shell with a private home.

Checks switching the plugin on, locking, the monitor going off and on, and the
recovery command. Takes about half a minute.
"""
import json, os, shutil, subprocess, sys, time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from nest import Nest, PASSWORD, SHELL

look = json.loads(sys.argv[1]) if len(sys.argv) > 1 else {"layout": "big", "avatar": True, "ring": True, "effect": "stars"}
shots = Path(os.environ.get("SHOTS", "/tmp"))

with Nest(settings={"everywhere": look}, main="import Quickshell\nShellRoot {}\n") as n:
    n.shell.terminate()
    n.shell.wait()
    (n.dir / "bin/hyprctl").unlink()
    (n.dir / "bin/omarchy-hyprland-session-lock-stranded").unlink()
    config = n.dir / "hyprland.lua"
    config.write_text('hl.monitor({ output = "", mode = "1600x900", position = "0x0", scale = 1 })\n'
                      'hl.config({ misc = { disable_hyprland_logo = true, disable_splash_rendering = true } })\n')
    n.env.update(HYPRLAND_NO_SD_VARS="1", HYPRLAND_NO_SD_NOTIFY="1", HYPRLAND_NO_SD_TARGET="1", HYPRLAND_NO_CRASHREPORTER="1")
    outer = n.env["WAYLAND_DISPLAY"]
    relay = n.run / "relay"
    n._start(["python3", "-I", str(Path(__file__).with_name("relay.py")), str(relay), str(n.run / outer)], n.log)
    n.wait(relay.exists, "the relay")
    n.env["WAYLAND_DISPLAY"] = str(relay)
    n._start(["Hyprland", "--config", str(config)], open(n.dir / "hypr.log", "w"))
    n.wait(lambda: list((n.run / "hypr").glob("*/.socket.sock")), "Hyprland")
    n.env["HYPRLAND_INSTANCE_SIGNATURE"] = next((n.run / "hypr").glob("*/.socket.sock")).parent.name
    n.env["WAYLAND_DISPLAY"] = n.wait(lambda: next((p.name for p in n.run.glob("wayland-*[0-9]") if p.name != outer), None), "its display")
    # The plugin as it would be installed, except for the stand-in password check.
    target = n.home / ".config/omarchy/plugins/io.github.calavan.omadusk"
    target.parent.mkdir(parents=True)
    shutil.copytree(n.plugin, target)
    n.conf = SHELL
    n.start_shell()
    ask = lambda *a: n.cmd("omarchy-shell", *a).stdout.strip()
    n.wait(lambda: ask("lock", "isLocked") == "false", "the shell", 25)

    active = lambda: next((p for p in json.loads(n.cmd("omarchy-plugin-list", "--json").stdout or "[]") if p["id"] == "io.github.calavan.omadusk"), None)
    print("before enabling:", n.cmd("omarchy-plugin-list").stdout.count("io.github.calavan.omadusk"), "entry for io.github.calavan.omadusk")
    r = n.cmd("omarchy-plugin-enable", "io.github.calavan.omadusk")
    print("enable:", r.returncode, (r.stdout + r.stderr).strip()[-200:])
    time.sleep(2)
    n.shell.terminate(); n.shell.wait(); n.start_shell()
    n.wait(lambda: ask("lock", "isLocked") == "false", "the shell after a restart", 25)

    status = lambda: json.loads(ask("lock", "status"))
    n.wait(lambda: status()["passwordPam"], "the password check")
    assert ask("lock", "lock") == "ok"
    n.wait(lambda: status()["secure"], "a secure lock")
    time.sleep(1.5)
    n.shot(shots / "hypr-lock.png")
    n.type("not it")
    n.wait(lambda: "Error while authenticating" in n.logs(), "the wrong password to be refused")
    time.sleep(0.5)
    assert status()["locked"]
    n.shot(shots / "hypr-wrong.png")
    name = json.loads(n.cmd("hyprctl", "monitors", "-j").stdout)[0]["name"]
    monitor = lambda: json.loads(n.cmd("hyprctl", "monitors", "-j").stdout)[0]
    for state in ("off", "on") * 3:
        n.cmd("hyprctl", "dispatch", f'hl.dsp.dpms({{ action = "{state}" }})')
        n.wait(lambda: monitor()["dpmsStatus"] == (state == "on"), f"the monitor to turn {state}", 3)
        time.sleep(0.3)
        assert n.shell.poll() is None and status()["secure"], state
    print("monitor off and on three times: still locked")
    seen = set()
    for size in ("1280x720", "1600x900", "1024x768", "1600x900") * 3:
        n.cmd("hyprctl", "eval", f'hl.monitor({{ output = "{name}", mode = "{size}", position = "0x0", scale = 1 }})')
        time.sleep(0.12)
        seen.add((monitor()["width"], monitor()["height"]))
        assert n.shell.poll() is None, "the shell died on a mode change"
    assert len(seen) >= 3, f"the resolution never changed: {seen}"
    time.sleep(0.5)
    assert status()["secure"]
    print("twelve quick mode changes: still locked")
    n.type(PASSWORD)
    n.wait(lambda: not status()["locked"], "the unlock")
    print("unlocked")
    assert ask("lock", "lock") == "ok"
    n.wait(lambda: status()["secure"], "a second lock")
    n.type(PASSWORD)
    n.wait(lambda: not status()["locked"], "the second unlock")

    ours = [l for l in n.problems() if "io.github.calavan.omadusk" in l]
    assert not ours, ours
    # The app's switch to Omarchy's own lock and back, with the real restart.
    n.shell.terminate(); n.shell.wait()
    n.cmd("hyprctl", "dispatch", 'hl.dsp.exec_cmd("omarchy-launch-shell")')
    n.wait(lambda: ask("lock", "status").startswith("{") and status()["passwordPam"], "the shell from its launcher", 25)
    config = lambda: json.loads((n.home / ".config/omarchy/shell.json").read_text())
    def switch(kind):
        r = subprocess.run([str(target / "switch.sh"), kind], env=n.env, capture_output=True, text=True, timeout=100)
        print("switch", kind + ":", r.returncode, (r.stdout + r.stderr).strip()[-300:])
        return r.returncode
    ours_on = lambda: any(p["id"] == "io.github.calavan.omadusk" for p in config()["plugins"])
    original_off = lambda: "omarchy.lock" in config().get("disabledPlugins", [])
    assert switch("stock") == 0 and not ours_on() and not original_off(), config()
    assert switch("own") == 0 and ours_on() and original_off(), config()
    # One that cannot load gives way to Omarchy's.
    service = (target / "Service.qml").read_text()
    assert switch("stock") == 0
    (target / "Service.qml").write_text("import QtQuick\nItem { nonsense")
    assert switch("own") != 0 and not ours_on() and not original_off(), config()
    (target / "Service.qml").write_text(service)
    # The original really locks. Its password check is the real one, so nothing is typed.
    assert ask("lock", "lock") == "ok"
    n.wait(lambda: status()["secure"], "Omarchy's lock")
    time.sleep(1.5)
    n.shot(shots / "hypr-stock.png")
    assert switch("own") != 0 and not ours_on(), "no switching while locked"
    print("Omarchy's own lock is back, and locks")
