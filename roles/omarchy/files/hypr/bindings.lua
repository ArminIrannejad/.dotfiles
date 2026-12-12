-- Keep only your personal keybinding overrides here. Add new bindings with
-- o.bind or replace defaults with o.rebind.

-- See current bindings and descriptions:
--   omarchy menu keybindings --print

-- To disable every Omarchy default binding, set this in
-- ~/.config/hypr/hyprland.lua before require("default.hypr.omarchy"), then add
-- only the bindings you want below:
--   omarchy_default_bindings = false

-- To disable only the preinstalled app/webapp bindings, set this in the same
-- place in ~/.config/hypr/hyprland.lua:
--   omarchy_preinstalled_bindings = false

-- Add a new binding. xdg-terminal-exec opens the default terminal.
-- o.bind("SUPER + SHIFT + R", "SSH", "xdg-terminal-exec -e ssh your-server")

-- Change an existing binding. o.rebind takes the same arguments as o.bind.
-- This example replaces the default file manager with Flea.
-- o.rebind("SUPER + SHIFT + F", "File manager", { launch = "flea" })

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")

-- Logitech MX Keys examples:
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, { panel = "omarchy.emojis" })

-- ---------------------------------------------------------------------------
-- GlazeWM-style layout (Alt is swapped to Super in input.lua).
-- Base layer: + [ { ( & = ) } ] *  -> workspaces 1..10.
-- Keycodes: 1-0 = code:10-19, = = code:21, [ = code:34, ] = code:35.
-- ---------------------------------------------------------------------------
local workspace_keys = {
  { "SUPER + SHIFT + code:21", 1 },  -- +
  { "SUPER + code:34", 2 },          -- [
  { "SUPER + SHIFT + code:34", 3 },  -- {
  { "SUPER + SHIFT + code:18", 4 },  -- (
  { "SUPER + SHIFT + code:16", 5 },  -- &
  { "SUPER + code:21", 6 },          -- =
  { "SUPER + SHIFT + code:19", 7 },  -- )
  { "SUPER + SHIFT + code:35", 8 },  -- }
  { "SUPER + code:35", 9 },          -- ]
  { "SUPER + SHIFT + code:17", 10 }, -- *
}
for _, w in ipairs(workspace_keys) do
  o.rebind(w[1], "Switch to workspace " .. w[2], o.workspaces.focus(w[2]))
end

-- Super + 1..0 moves the window to that workspace and follows it.
for workspace = 1, 10 do
  o.rebind("SUPER + code:" .. tostring(workspace + 9), "Move window to workspace " .. workspace, o.workspaces.move_window(workspace))
end

-- Launchers
o.rebind("SUPER + E", "File manager", { omarchy = "files" })
o.rebind("SUPER + B", "Browser", { omarchy = "browser" })
o.rebind("SUPER + Y", "YouTube", { webapp = "https://youtube.com/" })

-- GlazeWM-style focus and move: Alt+hjkl moves focus, Alt+Shift+hjkl moves
-- the window. Replaces Super+J (toggle split), Super+K (keybindings) and
-- Super+L (cycle layout).
local move_directions = {
  { "H", "l", "left" },
  { "J", "d", "down" },
  { "K", "u", "up" },
  { "L", "r", "right" },
}
for _, d in ipairs(move_directions) do
  o.rebind("SUPER + " .. d[1], "Focus on " .. d[3] .. " window", hl.dsp.focus({ direction = d[2] }))
  o.rebind("SUPER + SHIFT + " .. d[1], "Move window " .. d[3], hl.dsp.window.move({ direction = d[3] }))
end
