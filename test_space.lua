local press, event, timer, elapsed, enabled, emitted, launches
hl = {
  dsp = { window = { fullscreen = function() end }, exec_cmd = function() return "start" end,
          send_key_state = function(opts) return opts.state end },
  dispatch = function(value)
    if value == "start" then launches = launches + 1 else emitted = emitted .. value end
  end,
  timer = function(fn, opts) timer, elapsed = fn, opts.timeout end,
  bind = function(key, fn)
    if key == "SPACE" then press = fn end
    return {set_enabled = function(_, value) enabled[key] = value end}
  end,
  on = function(_, fn) event = fn end
}
-- Mock the runtime flag so tests never send real modifier events.
local flag
io.open = function()
  return {write = function(_, s) flag = s end, close = function() return true end}
end
local setup = dofile("width.lua")
enabled, emitted, launches = {}, "", 0
assert(not setup(false)() and not press)
local held = setup(true)
press()
event(65, 0, 0)
timer()
assert(emitted == "downup" and launches == 0)
press()
local stale = timer
event(38, 0, 1)
event(65, 0, 0)
assert(emitted == "downupdownup")
press()
stale()
assert(not held() and elapsed == 200)
timer()
assert(held() and flag == "+" and launches == 1)
event(45, 0, 1)
event(65, 0, 0)
assert(not held() and flag == "-" and enabled.SPACE)
press()
event(36, 0, 1)
assert(enabled.RETURN)
event(36, 0, 0)
event(65, 0, 0)
timer()
assert(not enabled.RETURN and launches == 1 and emitted == "downupdownup")
