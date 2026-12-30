# Omarchy MacMode

[![Version](https://badgen.net/github/tag/jonaprieto/omarchy-macmode?label=version)](https://github.com/jonaprieto/omarchy-macmode/releases/latest)
[![Omarchy plugin](https://badgen.net/badge/Omarchy/plugin/orange)](https://omarchy.org)
[![Built with QML](https://badgen.net/badge/built%20with/QML/green)](https://doc.qt.io/qt-6/qtqml-index.html)
[![License: MIT](https://badgen.net/badge/license/MIT/blue)](LICENSE)
[![Build and test](https://github.com/jonaprieto/omarchy-macmode/actions/workflows/test.yml/badge.svg)](https://github.com/jonaprieto/omarchy-macmode/actions/workflows/test.yml)

Switch between Mac and [Omarchy](https://omarchy.org) shortcuts from the bar. In Mac mode, either Alt key becomes ⌘ Command. You can also hold **Space** for 200 ms to use it as Super.

<img src="preview.png" alt="MacMode with Mac shortcuts and English selected, showing both Command keys beside the space bar" width="405">

## Install

Use Omarchy with a Lua-based Hyprland configuration. MacMode sets the keyboard layouts to **US English and Latin American Spanish** in both modes. The AltGr mapping uses the extra `< >` key on an ISO keyboard.

```bash
sudo pacman -S --needed gcc wayland libxkbcommon python
omarchy plugin add https://github.com/jonaprieto/omarchy-macmode.git --enable
~/.config/omarchy/plugins/jonaprieto.macmode/setup
omarchy restart shell
```

The plugin adds the bar icon. The setup script builds the Space helper, backs up `~/.config/hypr/hyprland.lua` before adding the keyboard profile, and reloads Hyprland. Run setup as your regular user.

## Try it

1. Click the **keyboard icon** and choose **⌘ Mac**. The bar now shows ⌘ beside EN or ES.
2. Hold **Space** for a moment and press **K** to open the shortcut picker. Tap Space normally to type a space.
3. Right-click or scroll over the icon to switch languages. Click **Omarchy** in the menu to restore standard shortcuts and Space behavior.

If you see two language indicators, hide the built-in one with `omarchy plugin disable omarchy.keyboard-layout`.

## Where did Super go?

| Physical key | Mac mode |
| --- | --- |
| Left Alt or AltGr | ⌘ Command (Super) |
| Left Windows | ⌥ Option (Alt) |
| ISO `< >` | AltGr |
| Space held for 200 ms | Super until release |

Ctrl and Fn stay in place. For `<` and `>`, use Shift with comma or period in English and AltGr with comma or period in Spanish.

## Shortcuts

| In Mac mode | Action |
| --- | --- |
| ⌘ Space | Open the Omarchy launcher |
| Space + Return | Toggle full width |
| ⌘ Return | Toggle fullscreen |
| ⌘ Tab / ⌘ Shift Tab | Cycle windows in the current workspace |
| ⌘ ` | Next window of the same app |
| ⌃ ← / → | Previous or next workspace |
| ⌃ ⌘ Q | Lock the screen |
| ⌘ W / ⌘ Q | Close a tab / close a window |
| ⌘ T / Shift T / N | New tab, reopen the closed tab, new window |
| ⌘ C / V / X / A | Copy, paste, cut, select all |
| ⌘ S / Z / Shift Z | Save, undo, redo |
| ⌘ F / R / L / O / P / D | Same as Ctrl with that letter: find, reload, address bar and so on |
| ⌘ B / I / U | Bold, italic, underline |
| ⌘ / | Toggle a comment in code editors |
| ⌘ − / = | Zoom out or in |
| ⌘ , | Open preferences in supported apps |
| ⌘ ← / → | Go to the start or end of the line |
| ⌘ ↑ / ↓ | Go to the start or end of the document |
| ⌥ ← / → | Move by word |
| Shift with any of those arrows | Select instead of move |
| ⌘ ⌫ | Delete to the start of the line |
| ⌥ ⌫ / ⌥ Delete | Delete the previous or next word |
| ⌘ Shift 3 / 4 | Capture a monitor or region with Snipdeck if installed, otherwise with Omasnap |
| ⌘ Shift 5 | Open Snipdeck if installed in `~/.local/bin` |

Undo, redo, zoom, word movement and deletion repeat while you hold the keys.

Some of these replace an Omarchy shortcut. Hold Space instead of ⌘ to get the original: Space + ← focuses the window on the left, Space + F is fullscreen, Space + T toggles floating. ⌘ K and ⌘ with a number keep their Omarchy actions in both cases.

Space + Return works even before the 200 ms delay. Holding Space alone in Mac mode disables automatic space repetition.

In terminals, ⌘ Z sends the undo key that Bash, Zsh and Claude Code understand (not in Kitty, which uses it for the font size). ⌘ W closes the window and ⌘ T opens a new one if the terminal has no tabs. Shortcuts with no terminal equivalent, such as save, cut and redo, do nothing there, so no control sequence reaches the shell.

## Update

```bash
omarchy plugin update jonaprieto.macmode
~/.config/omarchy/plugins/jonaprieto.macmode/setup
```

## Remove

Remove the three lines starting with `-- MacMode keyboard profiles` from `~/.config/hypr/hyprland.lua`. Disabling the bar icon alone leaves the keyboard profile loaded.

```bash
hyprctl reload
hyprctl configerrors
omarchy plugin remove jonaprieto.macmode
```

If you hid the original indicator, run `omarchy plugin enable omarchy.keyboard-layout`. The compiled helper remains at `~/.local/lib/omarchy-macmode/super`.

<details>
<summary>How it works and how to test it</summary>

Hyprland handles the tap and hold timing. A small Wayland helper watches a flag in `XDG_RUNTIME_DIR` and sends only the Super modifier. It releases Super on reload or after a 30-second safety timeout and exits after a minute idle.

MacMode puts its `menus` directory first in Hyprland’s PATH so the Omarchy, tmux and Herdr shortcut pickers can display ⌘ Super and ⌥ Alt. The mode persists across logins. The language may reset to English on login.

Run these checks from the repository root with Python 3, Lua and a C compiler installed.

```bash
python3 -B -m unittest
lua test_space.lua
lua test_shortcuts.lua
cc -Wall -Werror -O2 super.c -o /tmp/macmode-super -lwayland-client -lxkbcommon
omarchy plugin validate "$PWD"
```

</details>

## Optional selection copying in Foot

To paste highlighted text with ⌘V, add this line at the end of the
`[main]` section in `~/.config/foot/foot.ini` after creating the file below.

```ini
include=~/.local/state/omarchy/macmode-foot.ini
```

Create the empty file with `touch ~/.local/state/omarchy/macmode-foot.ini`,
then switch to Omarchy and back to Mac from the widget. Open a new Foot
window after changing modes. In Mac mode selecting text replaces the clipboard
and may save it in clipboard history. In Omarchy mode Foot uses its normal
settings. Hold Shift while dragging if tmux or another program captures the mouse.
To opt out, remove the include line and then the file.

## License

[MIT](LICENSE), the same as Omarchy.
