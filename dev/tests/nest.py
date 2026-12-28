"""A hidden desktop for testing the lock for real.

Starts Sway with no visible output, a private home and runtime folder, and a
Quickshell that loads the plugin. The password check is a stand-in (the right
password is "open sesame"), so the real one and its lockout are never touched.
"""
import json, os, shutil, signal, subprocess, tempfile, time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SHELL = Path(os.environ.get("OMARCHY_PATH", "/usr/share/omarchy")) / "shell"
PASSWORD = "open sesame"


class Nest:
    def __init__(self, plugin=ROOT.parent, size="1920x1080", background=None, theme=None,
                 settings=None, main=None, patch=None, env=None, files=None, song=None):
        self.dir = Path(tempfile.mkdtemp(prefix="bblock-"))
        d = self.dir
        self.home, self.run, self.conf = d / "home", d / "run", d / "shell"
        for p in (self.home / ".config/omarchy", self.home / ".local/state/omarchy/current", self.conf, d / "bin", d / "pam"):
            p.mkdir(parents=True)
        self.run.mkdir(mode=0o700)
        for item in SHELL.iterdir():
            if item.name != "shell.qml":
                (self.conf / item.name).symlink_to(item)
        self.plugin = self.conf / "lock"
        shutil.copytree(plugin, self.plugin, ignore=shutil.ignore_patterns(".git", "dev", "docs"))
        service = self.plugin / "Service.qml"
        text = service.read_text()
        assert text.count('config: "omarchy-lock-password"') == 1
        text = text.replace('config: "omarchy-lock-password"', f'config: "omarchy-lock-password"\n    configDirectory: "{d}/pam"')
        service.write_text(text)
        if patch:
            patch(self.plugin)
        check = d / "check.sh"
        check.write_text(f'#!/bin/bash\nIFS= read -r -d "" p\n[[ $p == "{PASSWORD}" ]]\n')
        check.chmod(0o755)
        (d / "pam/omarchy-lock-password").write_text(
            f"auth required pam_exec.so quiet expose_authtok {check}\naccount required pam_permit.so\n")
        # Stand-ins, so nothing touches the real display, keyboard light or shell.
        for name in ("omarchy-system-wake", "omarchy-brightness-keyboard", "omarchy-brightness-display",
                     "omarchy-hyprland-session-lock-stranded", "hyprctl"):
            f = d / "bin" / name
            f.write_text(f'#!/bin/bash\necho "{name} $*" >> "{d}/calls.log"\n' + ("exit 1\n" if "stranded" in name else ""))
            f.chmod(0o755)
        current = self.home / ".local/state/omarchy/current"
        name = theme or (Path.home() / ".local/state/omarchy/current/theme.name").read_text().strip()
        source = next(p for p in (Path.home() / ".config/omarchy/themes" / name, SHELL.parent / "themes" / name) if p.is_dir())
        if theme:
            shutil.copytree(source, current / "theme", symlinks=False)
        else:
            shutil.copytree(Path.home() / ".local/state/omarchy/current/theme", current / "theme")
        (current / "theme.name").write_text(name + "\n")
        if background is None:
            found = sorted((current / "theme/backgrounds").glob("*"))
            background = found[0] if found else None
        if background:
            (current / "background").symlink_to(background)
        if settings is not None:
            (self.home / ".config/omarchy/omadusk.json").write_text(
                settings if isinstance(settings, str) else json.dumps(settings))
        for rel, body in (files or {}).items():
            f = self.home / rel
            f.parent.mkdir(parents=True, exist_ok=True)
            f.write_text(body)
        (self.conf / "shell.qml").write_text(main or (
            'import QtQuick\nimport Quickshell\nimport "lock" as Lock\n'
            'ShellRoot { Lock.Service { objectName: "service" } }\n'))
        self.env = {k: v for k, v in os.environ.items()
                    if k not in ("WAYLAND_DISPLAY", "DISPLAY", "HYPRLAND_INSTANCE_SIGNATURE", "SWAYSOCK", "HYPRLAND_CMD")}
        self.env.update(HOME=str(self.home), XDG_RUNTIME_DIR=str(self.run), WLR_BACKENDS="headless",
                        WLR_LIBINPUT_NO_DEVICES="1", PATH=f"{d}/bin:" + os.environ["PATH"],
                        XDG_CONFIG_HOME=str(self.home / ".config"), XDG_CACHE_HOME=str(self.home / ".cache"),
                        XDG_STATE_HOME=str(self.home / ".local/state"), QT_QPA_PLATFORM="wayland",
                        # No session bus: tests must not see the real music players.
                        DBUS_SESSION_BUS_ADDRESS="unix:path=/nonexistent", **(env or {}))
        (d / "sway.conf").write_text(f"output HEADLESS-1 resolution {size} position 0 0\nxwayland disable\n")
        self.log = open(d / "qs.log", "w+")
        self.procs = []
        self._start(["sway", "-c", str(d / "sway.conf")], open(d / "sway.log", "w"))
        self._wait(lambda: list(self.run.glob("wayland-*[0-9]")), "sway")
        self.env["WAYLAND_DISPLAY"] = next(p.name for p in self.run.glob("wayland-*[0-9]"))
        self.env["SWAYSOCK"] = str(next(self.run.glob("sway-ipc.*")))
        if song:
            bus = f"unix:path={self.run}/bus"
            self._start(["dbus-daemon", "--session", "--nofork", "--address=" + bus], subprocess.DEVNULL)
            self._wait((self.run / "bus").exists, "the private bus")
            self.env["DBUS_SESSION_BUS_ADDRESS"] = bus
            self._start(["python3", "-I", str(ROOT / "tests/mpris.py"), *song], self.log)
        self.start_shell()

    def _start(self, command, out):
        p = subprocess.Popen(command, env=self.env, stdout=out, stderr=subprocess.STDOUT, start_new_session=True)
        self.procs.append(p)
        return p

    def start_shell(self):
        self.shell = self._start(["quickshell", "--no-color", "--path", str(self.conf)], self.log)

    def _wait(self, check, what, seconds=15):
        end = time.time() + seconds
        while time.time() < end:
            try:
                value = check()
            except Exception:
                value = None
            if value:
                return value
            time.sleep(0.05)
        raise AssertionError(f"timed out waiting for {what}\n{self.logs()[-3000:]}")

    wait = _wait

    def cmd(self, *args, **kw):
        return subprocess.run(args, env=self.env, capture_output=True, text=True, timeout=10, **kw)

    def ipc(self, *args, target="lock"):
        return self.cmd("quickshell", "ipc", "--path", str(self.conf), "call", target, *args).stdout.strip()

    def status(self):
        r = self.cmd("quickshell", "ipc", "--path", str(self.conf), "call", "lock", "status")
        if not r.stdout.startswith("{"):
            raise AssertionError(f"no answer; exit code of the shell: {self.shell.poll()}; {r.stdout[-300:]} {r.stderr[-300:]}\n{self.logs()[-1500:]}")
        return json.loads(r.stdout)

    def lock(self):
        self._wait(lambda: self.status()["passwordPam"], "the password check")
        assert self.ipc("lock") == "ok"
        self._wait(lambda: self.status()["secure"], "a secure lock")

    def type(self, text, enter=True):
        # The pauses let the lock see the test keyboard arrive before it types.
        self.cmd("wtype", "-s", "250", text, *(["-k", "Return"] if enter else []), "-s", "150")

    def shot(self, path):
        Path(path).parent.mkdir(parents=True, exist_ok=True)
        r = self.cmd("grim", str(path))
        assert r.returncode == 0, r.stderr

    def output(self, state):
        return self.cmd("swaymsg", "output", "HEADLESS-1", state)

    def calls(self):
        f = self.dir / "calls.log"
        return f.read_text() if f.exists() else ""

    def logs(self):
        return (self.dir / "qs.log").read_text()

    def problems(self):
        return [l for l in self.logs().splitlines()
                if any(w in l for w in ("TypeError", "ReferenceError", "is not a type", "Cannot assign", "Unable to assign",
                                        "Binding loop", "is not defined", "Failed to load", "unavailable", "Cannot override",
                                        "Argument missing"))
                # Omarchy's own, when a program is stopped before it has read its texts.
                and not ("WatchedFile.qml" in l and "delayed function evaluation" in l)]

    def close(self):
        for p in reversed(self.procs):
            try:
                os.killpg(p.pid, signal.SIGTERM)
                p.wait(5)
            except ProcessLookupError:
                pass
            except subprocess.TimeoutExpired:
                os.killpg(p.pid, signal.SIGKILL)
        self.log.close()
        shutil.rmtree(self.dir, ignore_errors=True)

    def __enter__(self):
        return self

    def __exit__(self, *_):
        self.close()
