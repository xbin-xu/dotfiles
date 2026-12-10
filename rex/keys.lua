---@diagnostic disable: undefined-global
-- Rex keybindings ported from herdr and tmux.
-- Tmux: session > window > pane
-- Herdr: workspace > tab > pane
-- Rex: session > tab > block

local bind = rex.bind
local unbind = rex.unbind

local prefix_key = "ctrl+a"
local prefix = prefix_key .. ">"
local hjkl = { h = "left", j = "down", k = "up", l = "right" }

-- Terminal ====================================================================
bind(prefix .. "shift+r", "client.config.reload")
bind(prefix .. "shift+;", "client.palette.toggle")
bind(prefix .. "b", "client.sidebar.toggle")
bind(prefix .. "alt+g", "lazygit_popup")

-- Multiplexer =================================================================
-- == Readline =================================================================
local function forward_key(key)
  return function(ctx)
    rex.block.call("com.superlogical.terminal", "input", {
      block_id = ctx.block_id,
      parts = { { key = key } },
    })
    return true
  end
end

-- pane.send_key hands the key to Rex's own bindings first, so a ctrl+a sent
-- that way starts another sequence instead of reaching the pane. forward_key
-- writes it through the terminal's input method, which skips bindings.
bind(prefix .. prefix_key, forward_key(prefix_key))
for key in pairs(hjkl) do
  bind("ctrl+a>ctrl+" .. key, forward_key("ctrl+" .. key))
end
unbind("ctrl+end")
for ch in ("dfvgcnp/[]"):gmatch(".") do
  unbind("ctrl+" .. ch)
end

-- == Session ==================================================================
bind(prefix .. "s", "session.switch")
bind(prefix .. "d", "client.window.close")
bind(prefix .. "shift+d", "session.close")
bind(prefix .. "u", "session.undo_close")
bind(prefix .. "shift+n", "session.new")
bind(prefix .. "shift+4", "session.rename") -- $
bind(prefix .. "shift+9", "session.previous") -- (
bind(prefix .. "shift+0", "session.next") -- )

-- == Tab ======================================================================
bind("alt+h", "client.tab.previous")
bind("alt+l", "client.tab.next")
bind(prefix .. "w", "client.tab.switch")
bind(prefix .. "g", "client.tab.switch")
bind(prefix .. "c", "client.tab.new")
bind(prefix .. "shift+7", "client.tab.close") -- &
bind(prefix .. ",", "client.tab.rename")
bind(prefix .. "p", "client.tab.previous")
bind(prefix .. "n", "client.tab.next")
-- bind(prefix .. "shift+p", "client.tab.move.backward")
-- bind(prefix .. "shift+n", "client.tab.move.forward")
bind(prefix .. "shift+h", "client.tab.move.backward")
bind(prefix .. "shift+l", "client.tab.move.forward")
bind(prefix .. "tab", "client.navigate.back")
bind(prefix .. "0", "client.tab.goto", { index = -1 })
for i = 1, 9 do
  bind(prefix .. tostring(i), "client.tab.goto", { index = i })
end

-- == Block ====================================================================
bind(prefix .. "-", "pane.split", { direction = "down" })
bind(prefix .. "shift+\\", "pane.split", { direction = "right" })
bind(prefix .. "x", "pane.close")
bind(prefix .. "shift+t", "pane.rename")
bind(prefix .. "f", "pane.float")
bind(prefix .. "z", "pane.zoom")
bind(prefix .. "o", "pane.focus_next")
bind(prefix .. ";", "pane.focus_previous")
bind(prefix .. "shift+e", "pane.balance")
bind(prefix .. "shift+1", "pane.move_to_tab") -- !
bind(prefix .. "shift+8", "pane.new_floating") -- *

for key, dir in pairs(hjkl) do
  bind(prefix .. key, "pane.focus", { direction = dir })
end

-- == Mode =====================================================================
local mode_exit_keys = { "q", "enter", "escape" }

-- === Move mode
rex.mode("move", { exclusive = true })
bind(prefix .. "m", "client.mode.enter", { name = "move" })
bind("move/t", "pane.move_to_tab")
for key in pairs(mode_exit_keys) do
  bind("move/" .. key, "client.mode.exit")
end
for key, dir in pairs(hjkl) do
  bind("move/" .. key, "pane.move", { direction = dir })
end

-- === Resize mode
rex.mode("resize", { exclusive = true })
bind(prefix .. "r", "client.mode.enter", { name = "resize" })
bind("resize/=", "pane.balance")
for key in pairs(mode_exit_keys) do
  bind("resize/" .. key, "client.mode.exit")
end
for key, dir in pairs(hjkl) do
  bind("resize/" .. key, "pane.resize", { direction = dir })
  bind("resize/" .. dir, "pane.resize", { direction = dir })
end

-- === Copy mode
bind(prefix .. "[", "pane.copy_mode.enter")
bind(prefix .. "]", "pane.paste")
bind("copy/shift+h", "pane.copy_mode.move", { to = "line_start" })
bind("copy/shift+l", "pane.copy_mode.move", { to = "line_end" })
for key in pairs(mode_exit_keys) do
  bind("copy/" .. key, "pane.copy_mode.exit")
end

-- == Action ===================================================================
-- A lazygit popup, the closest thing Rex has to tmux's display-popup.
--
-- No action starts a program in a floating layer: pane.new_floating always runs
-- a shell. So the first press creates the layer with session.new_layer, and
-- later presses hide and show it with session.set_layer_state.
--
-- The layer is found by its block's label on every press instead of being
-- remembered, because quitting lazygit ends its block and the layer with it.

-- The block's directory as a plain path, from the directory its shell last
-- reported: OSC 7 gives a file:// URL, and some terminals give a plain path.
local function block_dir(block_id)
  local r = rex.block.call("com.superlogical.terminal", "pwd", {
    block_id = block_id,
  })
  local url = r ~= nil and r.pwd or nil
  if url == nil then
    return nil
  end
  -- file://HOST/PATH: with an empty host a Windows path arrives as /C:/dir,
  -- which the shell wants as C:/dir, while a POSIX path keeps its slash.
  local path = url:gsub("^file://[^/]*", ""):gsub("^/(%a:/)", "%1")
  return path ~= "" and path or nil
end

rex.action({
  name = "lazygit_popup",
  title = "Toggle Lazygit Popup",
  category = "Pane",
  description = "Shows or hides a floating pane running lazygit.",
  run = function(ctx)
    local view, err = rex.session.view({})
    if err ~= nil then
      error(err, 0)
    end
    for _, w in ipairs(view.windows or {}) do
      for _, l in ipairs(w.layers or {}) do
        if l.kind == "floating" then
          for _, b in ipairs(l.blocks or {}) do
            if b.label == "lazygit" then
              local show = l.state == "minimized"
              rex.session.set_layer_state({
                layer_id = l.layer_id,
                state = show and "normal" or "minimized",
                focus = show,
              })
              return
            end
          end
        end
      end
    end
    rex.session.new_layer({
      bounds = { 0.05, 0.05, 0.9, 0.9 },
      focus = true,
      layout = rex.layout.block({
        flavor = "com.superlogical.terminal.shell",
        label = "lazygit",
        options = {
          command = { "lazygit" },
          cwd = block_dir(ctx.block_id),
        },
      }),
    })
  end,
})
