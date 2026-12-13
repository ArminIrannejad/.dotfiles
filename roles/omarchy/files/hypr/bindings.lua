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

local workspace_keys = {
  { "SUPER + SHIFT + code:21", 1 },
  { "SUPER + code:34", 2 },
  { "SUPER + SHIFT + code:34", 3 },
  { "SUPER + SHIFT + code:18", 4 },
  { "SUPER + SHIFT + code:16", 5 },
  { "SUPER + code:21", 6 },
  { "SUPER + SHIFT + code:19", 7 },
  { "SUPER + SHIFT + code:35", 8 },
  { "SUPER + code:35", 9 },
  { "SUPER + SHIFT + code:17", 10 },
}
for _, w in ipairs(workspace_keys) do
  o.rebind(w[1], "Switch to workspace " .. w[2], o.workspaces.focus(w[2]))
end

for workspace = 1, 10 do
  o.rebind("SUPER + code:" .. tostring(workspace + 9), "Move window to workspace " .. workspace, o.workspaces.move_window(workspace))
end

o.rebind("SUPER + E", "File manager", { omarchy = "files" })
o.rebind("SUPER + B", "Browser", { omarchy = "browser" })
o.rebind("SUPER + Y", "YouTube", { webapp = "https://youtube.com/" })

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

-- SUPER + K (Omarchy keybindings menu) is taken by focus-up above.
o.bind("SUPER + CTRL + SLASH", "Keybindings", { menu = "learn.keybindings" })

-- Resize mode: SUPER + R, then hjkl (SHIFT for small steps). Escape, Return or
-- SUPER + R leave it. Omarchy's own resize keys sit on code:20/21, which the
-- workspace keys above take over.
o.bind("SUPER + R", "Resize mode", hl.dsp.submap("resize"))
hl.define_submap("resize", function()
  local steps = {
    { "H", -50, 0 },
    { "L", 50, 0 },
    { "K", 0, -50 },
    { "J", 0, 50 },
  }
  for _, s in ipairs(steps) do
    hl.bind(s[1], hl.dsp.window.resize({ x = s[2], y = s[3], relative = true }), { repeating = true })
    hl.bind("SHIFT + " .. s[1], hl.dsp.window.resize({ x = s[2] / 5, y = s[3] / 5, relative = true }), { repeating = true })
  end
  hl.bind("Escape", hl.dsp.submap("reset"))
  hl.bind("Return", hl.dsp.submap("reset"))
  hl.bind("SUPER + R", hl.dsp.submap("reset"))
end)
