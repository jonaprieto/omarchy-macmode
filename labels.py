#!/usr/bin/python3
"""Format only shortcut columns. Keep dispatch data and descriptions intact."""
import json
import os
from pathlib import Path
import re
import subprocess
import sys

NAMES = {"SUPER": "⌘ Super", "ALT": "⌥ Alt"}
TOKEN = re.compile(r"\b(SUPER|ALT)\b")
TOOLS = {"omarchy-menu-keybindings", "omarchy-menu-tmux-keybindings",
         "omarchy-menu-herdr-keybindings"}


def format_record(line):
    chord, arrow, remainder = line.partition("→")
    if not arrow or "\t" in chord:
        return line
    shown = TOKEN.sub(lambda m: NAMES[m[0]], chord.rstrip())
    return shown.ljust(max(len(chord), len(shown) + 1)) + arrow + remainder


def main():
    tool = sys.argv.pop(1)
    if tool not in TOOLS:
        raise SystemExit(2)
    base = Path(os.environ.get("OMARCHY_PATH", "/usr/share/omarchy")) / "bin"
    command = [str(base / tool), *sys.argv[1:]]
    plain = "--print" in command or "-p" in command
    other = tool != "omarchy-menu-keybindings"
    if not other and sys.argv[1:2] not in (["--records"], ["--print"], ["-p"]):
        os.execv(command[0], command)
    mode = subprocess.run(["hyprctl", "getoption", "input:kb_file"], capture_output=True, text=True)
    mac = "/jonaprieto.macmode/mac.xkb" in mode.stdout
    if other and not mac:
        os.execv(command[0], command)
    if other and not plain:
        command.append("--print")
    result = subprocess.run(command, stdout=subprocess.PIPE, text=True)
    if result.returncode:
        raise SystemExit(result.returncode)
    data = result.stdout
    if not other and mac:
        # A conditional Return binding has no static chord for the menu scanner.
        chord = "SPACE + RETURN".ljust(36) + "→ Full width"
        if not plain:
            chord += '\tlua\thl.dsp.window.fullscreen({ mode = "maximized" })'
        data += chord + "\n"
    if mac:
        data = "".join(map(format_record, data.splitlines(True)))
    if other and not plain:
        key = "tmuxTitle" if "tmux" in tool else "herdrTitle"
        title = subprocess.check_output(["omarchy-i18n", "keybindings." + key], text=True).strip()
        screens = json.loads(subprocess.check_output(["hyprctl", "monitors", "-j"]))
        height = next((s["height"] for s in screens if s["focused"]), 900)
        subprocess.run(["omarchy-menu-select", title, "--", "--width", "800", "--height", str(height * 40 // 100)],
                       input=data, text=True, stdout=subprocess.DEVNULL)
    else:
        sys.stdout.write(data)


if __name__ == "__main__":
    main()
