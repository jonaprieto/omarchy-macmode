-- A tap is delivered before the next letter even when the keys overlap.
return function(mac)
  local path = os.getenv("XDG_RUNTIME_DIR") .. "/macmode-super"
  local function signal(value)
    local f = io.open(path, "w")
    if not f then return false end
    f:write(value)
    return f:close()
  end
  signal("-") -- release on reload, including when leaving Mac mode
  if not mac then return function() return false end end

  local pending, held = false, false
  local space, enter = 65, 36
  local width = hl.bind("RETURN", hl.dsp.window.fullscreen({ mode = "maximized" }))
  width:set_enabled(false)
  local spaceBind
  local start = hl.dsp.exec_cmd('"$HOME/.local/lib/omarchy-macmode/super"')

  local function tap()
    for _, state in ipairs({"down", "up"}) do
      hl.dispatch(hl.dsp.send_key_state({ mods = "", key = "space", state = state }))
    end
  end

  spaceBind = hl.bind("SPACE", function()
    local token = {}
    pending = token
    hl.timer(function()
      if pending ~= token or not signal("+") then return end
      pending, held = false, true
      spaceBind:set_enabled(false)
      hl.dispatch(start)
    end, { timeout = 200, type = "oneshot" })
  end)

  hl.on("input.keyboard.key", function(code, _, state)
    if state == 0 and code == enter then width:set_enabled(false) end
    if code == space and state == 0 then
      spaceBind:set_enabled(true)
      if held then signal("-") end
      held = false
      if pending then pending = false; tap() end
    elseif state == 1 and code ~= space and (pending or held) then
      spaceBind:set_enabled(false)
      local wasPending = pending
      pending = false
      if code == enter then
        -- Also cover a fast chord before the virtual modifier has arrived.
        width:set_enabled(true)
      elseif wasPending then
        tap()
      end
    end
  end)
  return function() return held end
end
