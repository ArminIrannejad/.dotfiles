require("hypr.workspaces")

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

hl.unbind("SUPER + ALT + SPACE")
o.bind("SUPER + D", "Apps", { ipc = "omarchy.dock.apps" })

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

o.rebind("SUPER + SHIFT + A", "Move workspace to left monitor", o.workspaces.move_to_monitor("l"))
o.rebind("SUPER + SHIFT + S", "Move workspace to right monitor", o.workspaces.move_to_monitor("r"))
o.rebind("SUPER + M", "Minimize window, or restore all on an empty workspace", os.getenv("HOME") .. "/.config/hypr/scripts/minimize-toggle")
o.bind("SUPER + SHIFT + D", "Google Maps", { webapp = "https://maps.google.com/", focus = true })

o.bind("SUPER + CTRL + SLASH", "Keybindings", { menu = "learn.keybindings" })
o.bind("SUPER + CTRL + SHIFT + L", "Screensaver", "omarchy-launch-screensaver force")
o.bind("CTRL + SHIFT + S", "Screenshot", "omarchy-capture-screenshot")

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
