-- Delay only a bare Space until release or the next key. A rolling
-- keystroke must receive its space before the next letter reaches the app.
local pending = false
local space, enter = 65, 36  -- XKB keycodes
local width = hl.bind("RETURN", hl.dsp.window.fullscreen({ mode = "maximized" }))
width:set_enabled(false)

local function emit(state)
  hl.dispatch(hl.dsp.send_key_state({ mods = "", key = "space", state = state }))
end

local spaceBind = hl.bind("SPACE", function()
  pending = true
end)

hl.on("input.keyboard.key", function(code, _, state)
  if state == 0 and code == enter then width:set_enabled(false) end
  if code == space and state == 0 then spaceBind:set_enabled(true) end
  if not pending then return end
  if code == space and state == 0 then
    pending = false
    emit("down")
    emit("up")
  elseif state == 1 and code ~= space then
    spaceBind:set_enabled(false)
    pending = false
    if code == enter then
      width:set_enabled(true)
    else
      emit("down")
      emit("up")
    end
  end
end)
