-- Shared workspaces 1-9 and 0 across all monitors, as in GlazeWM, instead of
-- Omarchy's per-monitor blocks (default/hypr/monitor-workspaces.lua).
--
-- Omarchy's keybindings, bar and event handlers all go through o.workspaces,
-- so replacing its functions here switches every caller over. Its event
-- handlers look up M.reconcile at call time, so a no-op stops the renumbering.

local M = o.workspaces

local function action(fn, expression)
  o.bind_expressions[fn] = expression
  return fn
end

local function regular(workspace)
  return workspace and not workspace.special and workspace.id > 0
end

M.reconcile = function() end

M.workspace_id = function(_, slot)
  return slot
end

-- Focus a workspace, switching to the monitor that shows it when it is visible
-- elsewhere, or creating it on the focused monitor.
function M.focus(slot)
  return action(function()
    hl.dispatch(hl.dsp.focus({ workspace = tostring(slot) }))
  end, "o.workspaces.focus(" .. slot .. ")")
end

function M.move_window(slot, follow)
  return action(function()
    local window = hl.get_active_window()
    if not window then
      return
    end

    hl.dispatch(hl.dsp.window.move({ workspace = tostring(slot), follow = follow ~= false, window = "address:" .. window.address }))
  end, "o.workspaces.move_window(" .. slot .. (follow == false and ", false" or "") .. ")")
end

function M.move_to_monitor(direction)
  return action(function()
    local workspace = hl.get_active_workspace()
    local target = hl.get_monitor(direction)
    if not regular(workspace) or not target then
      return
    end

    hl.dispatch(hl.dsp.workspace.move({ monitor = target.name }))
    hl.dispatch(hl.dsp.focus({ workspace = tostring(workspace.id) }))
  end, "o.workspaces.move_to_monitor(" .. string.format("%q", direction) .. ")")
end

-- Omarchy's default bindings were made from the per-monitor functions, so
-- bind them again from these.
for workspace = 1, 10 do
  local key = "code:" .. tostring(workspace + 9)
  o.rebind("SUPER + " .. key, "Switch to workspace " .. workspace, M.focus(workspace))
  o.rebind("SUPER + SHIFT + " .. key, "Move window to workspace " .. workspace, M.move_window(workspace))
  o.rebind("SUPER + SHIFT + ALT + " .. key, "Move window silently to workspace " .. workspace, M.move_window(workspace, false))
end

for _, d in ipairs({ { "LEFT", "l", "left" }, { "RIGHT", "r", "right" }, { "UP", "u", "up" }, { "DOWN", "d", "down" } }) do
  o.rebind("SUPER + SHIFT + ALT + " .. d[1], "Move workspace to " .. d[3] .. " monitor", M.move_to_monitor(d[2]))
end

-- Pull workspaces numbered in Omarchy's blocks (11 and up) down into 1-10.
local function migrate()
  for _, workspace in ipairs(hl.get_workspaces()) do
    if regular(workspace) and workspace.id > 10 and (workspace.windows or 0) > 0 then
      for id = 1, 10 do
        if not hl.get_workspace(id) then
          for _, window in ipairs(hl.get_windows()) do
            if window.workspace and window.workspace.id == workspace.id then
              hl.dispatch(hl.dsp.window.move({ workspace = tostring(id), follow = false, window = "address:" .. window.address }))
            end
          end
          break
        end
      end
    end
  end
end

hl.on("config.reloaded", migrate)
