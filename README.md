# Omarchy MacMode

Click the keyboard indicator to choose Omarchy or Mac mode and US English or Latin American Spanish. The key preview follows the selected mode. Right-click or scroll over the indicator to switch languages. A ⌘ appears in Mac mode. The mode persists across logins. The language survives mode switches and can reset to English on login.

## Keyboard

Mac mode maps both Alt keys to Command (Super), the left Windows key to Option (Alt), and the ISO angle-bracket key to AltGr. Ctrl and Fn are unchanged. Type < and > with Shift plus comma or period in English and AltGr plus comma or period in Spanish.

- Command+A/C/V/X, Q, Space and Return use Omarchy selection, clipboard, window close, launcher and fullscreen actions.
- Command+W/S/Z/Shift+Z/comma send the application shortcuts for closing a tab, saving, undoing, redoing and preferences. App support varies. Save and undo/redo are suppressed in tagged terminals to avoid shell control sequences.
- Command+Tab cycles windows on the current workspace. Add Shift to reverse.
- Command+Left/Right goes to the line boundaries. Option+Left/Right moves by word.

## Local setup

Designed for the Omarchy Lua configuration, Python 3 and an ISO keyboard. The layout pair applies globally. The widget reads the built-in AT keyboard first. Use the bar to change layouts for all matching keyboards together.

Copy BarWidget.qml, manifest.json, control.py, macmode.lua, mac.xkb, labels.py, width.lua, menus and i18n into ~/.config/omarchy/plugins/jonaprieto.macmode/. Add the following once at the end of ~/.config/hypr/hyprland.lua.

```lua
-- MacMode keyboard profiles
local macmode = loadfile(os.getenv("HOME") .. "/.config/omarchy/plugins/jonaprieto.macmode/macmode.lua")
if macmode then macmode() end
```

```bash
hyprctl reload
hyprctl configerrors
omarchy-shell shell rescanPlugins
omarchy plugin enable jonaprieto.macmode --before omarchy.keyboard-layout
omarchy plugin disable omarchy.keyboard-layout
omarchy restart shell
```

## Shortcut menus

Mac mode displays ⌘ Super (physical Alt or AltGr) and ⌥ Alt (physical Win). In either mode, hold Space and press Return to toggle full width. Super+Return still toggles fullscreen. A bare Space is sent on release or before the next letter. Holding it alone no longer repeats spaces. The Hyprland configuration prepends the plugin's menus directory to PATH for newly launched programs. Its three commands format the shortcut column in Omarchy, tmux and Herdr. Keep the three scripts in menus executable. Restart the shell after installing for the first time. Later mode changes refresh Super+K automatically. Reopen the tmux and Herdr pickers after switching modes.

## Restore

Remove the three lines above from hyprland.lua. Disabling the widget alone leaves the keyboard profile loaded.

```bash
hyprctl reload
hyprctl configerrors
omarchy plugin enable omarchy.keyboard-layout
omarchy plugin disable jonaprieto.macmode
```

## Screenshots in Mac mode

Command is physical Alt. Command+Shift+3 captures the focused monitor. Command+Shift+4 opens Omasnap's smart picker. Drag a region or click a window. Add Control to either shortcut for clipboard-only output. Command+Shift+5 opens Snipdeck (requires ~/.local/bin/snipdeck). Move a window to workspace 3, 4 or 5 with Control+Option+Command+Shift and the number. Standard Omarchy mode retains its original bindings.
