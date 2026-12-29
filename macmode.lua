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

local function send(mods, key)
  hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "down" }))
  hl.timer(function()
    hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "up" }))
  end, { timeout = 50, type = "oneshot" })
end

local function keys(mods, key)
  return function() send(mods, key) end
end

local function run(action)
  if type(action) == "function" then
    action()
  elseif type(action) == "string" then
    hl.exec_cmd(action)
  elseif action then
    hl.dispatch(action)
  end
end

local function active_terminal()
  local win = hl.get_active_window()
  return win and o.has_tag(win, "terminal") and win.class or nil
end

local with_tabs = { kitty = true, ["com.mitchellh.ghostty"] = true, wezterm = true }

local function by_tabs(tabbed, plain)
  return function(class) run(with_tabs[class] and tabbed or plain) end
end

local function shortcut(chord, title, action, options)
  options = options or {}
  o.rebind(chord, title, function()
    if options.omarchy and held() then return run(options.omarchy) end
    local class = active_terminal()
    if not class then
      run(action)
    elseif type(options.terminal) == "function" then
      options.terminal(class)
    else
      run(options.terminal)
    end
  end, { repeating = options.repeats })
end

local function undo_in_terminal(class)
  if class ~= "kitty" then send("CTRL SHIFT", "code:20") end
end

local function delete_to_line_start()
  send("SHIFT", "Home")
  send("", "BackSpace")
end

local function next_window_of_app()
  local active = hl.get_active_window()
  if not active then return end
  local same = {}
  for _, win in ipairs(hl.get_windows({ workspace = active.workspace })) do
    if win.class == active.class then table.insert(same, win) end
  end
  for index, win in ipairs(same) do
    if win.address == active.address then
      hl.dispatch(hl.dsp.focus({ window = same[index % #same + 1] }))
      hl.dispatch(hl.dsp.window.bring_to_top())
      return
    end
  end
end

local window = hl.dsp.window
local new_terminal = o.launch_terminal()

shortcut("SUPER + Z", "Undo", keys("CTRL", "Z"), { terminal = undo_in_terminal, repeats = true })
shortcut("SUPER + SHIFT + Z", "Redo", keys("CTRL SHIFT", "Z"), { repeats = true })
shortcut("SUPER + X", "Cut", keys("CTRL", "X"))
shortcut("SUPER + S", "Save", keys("CTRL", "S"), { omarchy = hl.dsp.workspace.toggle_special("scratchpad") })
shortcut("SUPER + W", "Close tab", keys("CTRL", "W"), {
  terminal = by_tabs(keys("CTRL SHIFT", "W"), window.close()), omarchy = window.close() })
shortcut("SUPER + T", "New tab", keys("CTRL", "T"), {
  terminal = by_tabs(keys("CTRL SHIFT", "T"), new_terminal), omarchy = window.float({ action = "toggle" }) })
shortcut("SUPER + SHIFT + T", "Reopen closed tab", keys("CTRL SHIFT", "T"), { omarchy = "omarchy-launch-tui btop" })
shortcut("SUPER + N", "New window", keys("CTRL", "N"), { terminal = new_terminal })
shortcut("SUPER + F", "Find", keys("CTRL", "F"), {
  terminal = function(class)
    send("CTRL SHIFT", (with_tabs[class] or class == "Alacritty") and "F" or "R")
  end,
  omarchy = window.fullscreen({ mode = "fullscreen" }) })
shortcut("SUPER + R", "Reload", keys("CTRL", "R"))
shortcut("SUPER + L", "Address bar", keys("CTRL", "L"), { omarchy = "omarchy-hyprland-workspace-layout-toggle" })
shortcut("SUPER + O", "Open", keys("CTRL", "O"), { omarchy = "omarchy-hyprland-window-pop" })
shortcut("SUPER + P", "Print or find a file", keys("CTRL", "P"))
shortcut("SUPER + D", "Bookmark or select next match", keys("CTRL", "D"))
shortcut("SUPER + B", "Bold", keys("CTRL", "B"))
shortcut("SUPER + I", "Italic", keys("CTRL", "I"), { omarchy = "omarchy-input-method cycle" })
shortcut("SUPER + U", "Underline", keys("CTRL", "U"))
shortcut("SUPER + SLASH", "Toggle comment", keys("CTRL", "code:61"), { omarchy = "omarchy-hyprland-monitor-scaling up" })
shortcut("SUPER + comma", "Preferences", keys("CTRL", "comma"), {
  terminal = keys("CTRL", "comma"), omarchy = "omarchy-shell notifications act" })
shortcut("SUPER + code:20", "Zoom out", keys("CTRL", "KP_Subtract"), {
  terminal = keys("CTRL", "KP_Subtract"), omarchy = window.resize({ x = -100, y = 0, relative = true }), repeats = true })
shortcut("SUPER + code:21", "Zoom in", keys("CTRL", "KP_Add"), {
  terminal = keys("CTRL", "KP_Add"), omarchy = window.resize({ x = 100, y = 0, relative = true }), repeats = true })

for _, side in ipairs({
  { arrow = "LEFT", key = "Left", edge = "Home", word = "B", line = "A", title = "Start", near = "Previous", direction = "l" },
  { arrow = "RIGHT", key = "Right", edge = "End", word = "F", line = "E", title = "End", near = "Next", direction = "r" },
}) do
  shortcut("SUPER + " .. side.arrow, side.title .. " of line", keys("", side.edge), {
    terminal = keys("CTRL", side.line), omarchy = hl.dsp.focus({ direction = side.direction }) })
  shortcut("SUPER + SHIFT + " .. side.arrow, "Select to " .. side.title:lower() .. " of line", keys("SHIFT", side.edge), {
    omarchy = window.swap({ direction = side.direction }) })
  shortcut("ALT + " .. side.arrow, side.near .. " word", keys("CTRL", side.key), {
    terminal = keys("ALT", side.word), repeats = true })
  shortcut("ALT + SHIFT + " .. side.arrow, "Select " .. side.near:lower() .. " word", keys("CTRL SHIFT", side.key), {
    terminal = keys("ALT SHIFT", side.key), repeats = true })
end
for _, side in ipairs({
  { arrow = "UP", edge = "Home", title = "start", direction = "u" },
  { arrow = "DOWN", edge = "End", title = "end", direction = "d" },
}) do
  shortcut("SUPER + " .. side.arrow, "Go to " .. side.title .. " of document", keys("CTRL", side.edge), {
    omarchy = hl.dsp.focus({ direction = side.direction }) })
  shortcut("SUPER + SHIFT + " .. side.arrow, "Select to " .. side.title .. " of document", keys("CTRL SHIFT", side.edge), {
    omarchy = window.swap({ direction = side.direction }) })
end
shortcut("SUPER + BACKSPACE", "Delete to start of line", delete_to_line_start, {
  terminal = keys("CTRL", "U"), omarchy = "omarchy-hyprland-window-transparency-toggle", repeats = true })
shortcut("ALT + BACKSPACE", "Delete previous word", keys("CTRL", "BackSpace"), {
  terminal = keys("ALT", "BackSpace"), repeats = true })
shortcut("ALT + DELETE", "Delete next word", keys("CTRL", "Delete"), {
  terminal = keys("ALT", "D"), repeats = true })

shortcut("SUPER + code:49", "Next window of this app", next_window_of_app, {
  terminal = next_window_of_app, omarchy = hl.dsp.workspace.toggle_special("qconsole") })
o.rebind("SUPER + RETURN", "Full screen", function()
  hl.dispatch(window.fullscreen({ mode = held() and "maximized" or "fullscreen" }))
end)
o.rebind("SUPER + TAB", "Next window", window.cycle_next())
o.bind("SUPER + TAB", "Raise window", window.bring_to_top())
o.rebind("SUPER + SHIFT + TAB", "Previous window", window.cycle_next({ next = false }))
o.rebind("CTRL + LEFT", "Previous workspace", hl.dsp.focus({ workspace = "m-1" }))
o.rebind("CTRL + RIGHT", "Next workspace", hl.dsp.focus({ workspace = "m+1" }))
o.rebind("SUPER + CTRL + Q", "Lock system", "omarchy-system-lock")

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
