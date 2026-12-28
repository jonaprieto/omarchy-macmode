"""Keep the selected layout when switching Hyprland shortcut profiles."""
import fcntl
import json
import os
from pathlib import Path
import subprocess
import sys
import time

STATE = Path.home() / ".local/state/omarchy/macmode"
KEYMAP = Path(__file__).resolve().with_name("mac.xkb")


def ctl(*args):
    return subprocess.check_output(["hyprctl", *args], text=True, timeout=5).strip()


def keyboards():
    return [k for k in json.loads(ctl("devices", "-j"))["keyboards"]
            if k["layout"] == "us,latam" and k["active_keymap"] in
            ("English (US)", "Spanish (Latin American)")]


def current(devices):
    k = next((k for k in devices if k["name"] == "at-translated-set-2-keyboard"), None)
    return (k or devices[0])["active_layout_index"]


def select(index):
    for k in keyboards():
        if k["active_layout_index"] != index:
            ctl("switchxkblayout", "--", k["name"], str(index))


def active():
    return str(KEYMAP) in ctl("getoption", "input:kb_file")


def update_foot(mac):
    # Only manage the opt-in include, never rewrite the user's foot.ini.
    profile = STATE.with_name("macmode-foot.ini")
    if profile.is_file():
        temp = profile.with_suffix(".ini.tmp")
        temp.write_text("[main]\nselection-target=both\n" if mac else "# Use Foot defaults\n")
        temp.replace(profile)


def apply(mac):
    STATE.parent.mkdir(parents=True, exist_ok=True)
    temp = STATE.with_suffix(".tmp")
    temp.write_text("mac\n" if mac else "omarchy\n")
    temp.replace(STATE)
    ctl("reload")
    for _ in range(30):
        time.sleep(0.1)
        if active() == mac and keyboards():
            errors = ctl("configerrors")
            if errors:
                raise RuntimeError(errors)
            update_foot(mac)
            return
    raise RuntimeError("Keyboard profile failed to load")


def run(action):
    devices = keyboards()
    if not devices:
        raise RuntimeError("MacMode keyboard layouts unavailable")
    index = current(devices)
    if action == "language":
        select(1 - index)
    elif action in ("en", "es"):
        select(int(action == "es"))
    elif action in ("mode", "mac", "omarchy"):
        previous = active()
        target = not previous if action == "mode" else action == "mac"
        try:
            if previous != target:
                apply(target)
        except Exception:
            apply(previous)
            raise
        finally:
            select(index)
    print(("mac" if active() else "omarchy") + ("-es" if current(keyboards()) else "-en"))


if __name__ == "__main__":
    with (Path(os.environ["XDG_RUNTIME_DIR"]) / "macmode.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        run(sys.argv[1])
