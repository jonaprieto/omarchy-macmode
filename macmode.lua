local home = os.getenv("HOME")
local dir = home .. "/.config/omarchy/plugins/jonaprieto.macmode/"
-- Only the three shortcut menu commands live in this directory.
local menus = dir .. "menus"
local path = os.getenv("PATH") or ""
if not (":" .. path .. ":"):find(":" .. menus .. ":", 1, true) then
  hl.env("PATH", menus .. ":" .. path)
end
local state = io.open(home .. "/.local/state/omarchy/macmode", "r")
local mac = state and state:read("*l") == "mac"
if state then state:close() end
hl.config({ input = { kb_layout = "us,latam", kb_variant = "" } })
local held = dofile(dir .. "width.lua")(mac)
if not mac then return end
hl.config({ input = { kb_file = dir .. "mac.xkb" } })

-- Omarchy already handles Cmd+A/C/V/X, Cmd+Q and Cmd+Space.
local function shortcut(chord, title, mods, key, terminalMods, terminalKey)
  o.rebind(chord, title, function()
    local m, k = mods, key
    local win = hl.get_active_window()
    for _, tag in ipairs(win and win.tags or {}) do
      if tag:gsub("%*$", "") == "terminal" then
        if not terminalKey then return end
        m, k = terminalMods, terminalKey
        break
      end
    end
    hl.dispatch(hl.dsp.send_key_state({ mods = m, key = k, state = "down" }))
    hl.timer(function()
      hl.dispatch(hl.dsp.send_key_state({ mods = m, key = k, state = "up" }))
    end, { timeout = 50, type = "oneshot" })
  end)
end

shortcut("SUPER + W", "Close tab", "CTRL", "W", "CTRL SHIFT", "W")
shortcut("SUPER + S", "Save", "CTRL", "S")
shortcut("SUPER + Z", "Undo", "CTRL", "Z")
shortcut("SUPER + SHIFT + Z", "Redo", "CTRL SHIFT", "Z")
shortcut("SUPER + comma", "Preferences", "CTRL", "comma", "CTRL", "comma")
shortcut("SUPER + LEFT", "Start of line", "", "Home", "CTRL", "A")
shortcut("SUPER + RIGHT", "End of line", "", "End", "CTRL", "E")
shortcut("ALT + LEFT", "Previous word", "CTRL", "Left", "ALT", "B")
shortcut("ALT + RIGHT", "Next word", "CTRL", "Right", "ALT", "F")
o.rebind("SUPER + RETURN", "Full screen", function()
  hl.dispatch(hl.dsp.window.fullscreen({ mode = held() and "maximized" or "fullscreen" }))
end)
o.rebind("SUPER + TAB", "Next window", hl.dsp.window.cycle_next())
o.bind("SUPER + TAB", "Raise window", hl.dsp.window.bring_to_top())
o.rebind("SUPER + SHIFT + TAB", "Previous window", hl.dsp.window.cycle_next({ next = false }))

-- Use physical number keys on both the US and Latin American layouts.
local snipdeck = home .. "/.local/bin/snipdeck"
local installed = io.open(snipdeck, "r")
if installed then installed:close() end
local capture_command = installed and snipdeck .. " --quick " or "omasnap "
local captures = {
  [3] = { "Screenshot focused monitor", "fullscreen" },
  [4] = { "Screenshot region or window", "smart" },
  [5] = { "Open Snipdeck" },
}
for number = 3, 5 do
  local key = "code:" .. (number + 9)
  local capture = captures[number]
  o.rebind("SUPER + SHIFT + " .. key, capture[1], capture[2] and capture_command .. capture[2] or snipdeck)
  if capture[2] then
    o.bind("SUPER + CTRL + SHIFT + " .. key, capture[1] .. " to clipboard", "omasnap " .. capture[2] .. " --copy")
  end
  o.bind("SUPER + CTRL + ALT + SHIFT + " .. key, "Move window to workspace " .. number,
    o.workspaces.move_window(number))
end
