local binds, sent, window, held = {}, {}, nil, false
local function dispatcher(name)
  return function(value) return { name = name, value = value } end
end
local windows = setmetatable({}, { __index = function(_, name) return dispatcher(name) end })
hl = {
  dsp = { window = windows, focus = dispatcher("focus"), layout = dispatcher("layout"),
          workspace = { toggle_special = dispatcher("special") },
          send_key_state = function(k) return k.state == "down" and (k.mods .. " " .. k.key):gsub("^ ", "") end },
  config = function() end, env = function() end,
  timer = function(fn) fn() end,
  get_active_window = function() return window end,
  get_windows = function() return { { address = 1, class = window.class }, { address = 2, class = window.class } } end,
  exec_cmd = function(command) table.insert(sent, command) end,
  dispatch = function(action)
    if action then table.insert(sent, type(action) == "table" and action.name or action) end
  end,
}
o = {
  rebind = function(chord, _, action, options) binds[chord] = { action, options or {} } end,
  bind = function(chord, _, action, options) binds[chord] = binds[chord] or { action, options or {} } end,
  has_tag = function(win, tag) return win.tag == tag end,
  launch_terminal = function() return function() table.insert(sent, "new terminal") end end,
  workspaces = { move_window = function() end },
}
os.getenv = function(name) return name == "HOME" and "/home/test" or "" end
io.open = function(path)
  if path:find("macmode$") then return { read = function() return "mac" end, close = function() end } end
end
local load = dofile
dofile = function() return function() return function() return held end end end
load("macmode.lua")

local function press(chord, class, tag)
  sent, window = {}, { address = 1, class = class, tag = tag }
  assert(binds[chord], chord .. " is not bound")[1]()
  return table.concat(sent, ", ")
end
local function check(chord, app, foot, ghostty)
  for class, expected in pairs({ app = app, foot = foot, ["com.mitchellh.ghostty"] = ghostty or foot }) do
    local got = press(chord, class, class ~= "app" and "terminal" or nil)
    assert(got == expected, ("%s in %s: expected %q, got %q"):format(chord, class, expected, got))
  end
end

check("SUPER + Z", "CTRL Z", "CTRL SHIFT code:20")
check("SUPER + SHIFT + Z", "CTRL SHIFT Z", "")
check("SUPER + X", "CTRL X", "")
check("SUPER + W", "CTRL W", "close", "CTRL SHIFT W")
check("SUPER + T", "CTRL T", "new terminal", "CTRL SHIFT T")
check("SUPER + N", "CTRL N", "new terminal")
check("SUPER + F", "CTRL F", "CTRL SHIFT R", "CTRL SHIFT F")
check("SUPER + SLASH", "CTRL code:61", "")
check("SUPER + code:20", "CTRL KP_Subtract", "CTRL KP_Subtract")
check("SUPER + SHIFT + LEFT", "SHIFT Home", "")
check("ALT + SHIFT + LEFT", "CTRL SHIFT Left", "ALT SHIFT Left")
check("SUPER + UP", "CTRL Home", "")
check("SUPER + BACKSPACE", "SHIFT Home, BackSpace", "CTRL U")
check("ALT + BACKSPACE", "CTRL BackSpace", "ALT BackSpace")
check("SUPER + code:49", "focus, bring_to_top", "focus, bring_to_top")
assert(press("SUPER + Z", "kitty", "terminal") == "")
for _, chord in ipairs({ "SUPER + Z", "ALT + LEFT", "SUPER + BACKSPACE" }) do
  assert(binds[chord][2].repeating, chord .. " does not repeat")
end
assert(binds["SUPER + CTRL + Q"] and binds["CTRL + LEFT"] and binds["CTRL + RIGHT"])

held = true
check("SUPER + W", "close", "close")
check("SUPER + LEFT", "focus", "focus")
check("SUPER + SHIFT + LEFT", "swap", "swap")
check("SUPER + F", "fullscreen", "fullscreen")
check("SUPER + SLASH", "omarchy-hyprland-monitor-scaling up", "omarchy-hyprland-monitor-scaling up")
