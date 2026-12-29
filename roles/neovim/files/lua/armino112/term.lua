-- Which terminal emulator Neovim is drawn in, seen through tmux.
--   require("armino112.term").has("kitty", "ghostty")
local M = {}

local name

local function detect()
  if name then return name end
  local parts = { vim.env.TERM or "", vim.env.TERM_PROGRAM or "" }
  -- Inside tmux, TERM/TERM_PROGRAM describe tmux; ask it for the attached
  -- client's TERM and XTVERSION reply (e.g. "xterm-ghostty ghostty 1.4.0").
  if vim.env.TMUX then
    local out = vim.system(
      { "tmux", "display-message", "-p", "#{client_termname} #{client_termtype}" },
      { text = true }
    ):wait()
    if out.code == 0 then parts = { out.stdout } end
  end
  name = table.concat(parts, " "):lower()
  return name
end

--- True if the terminal matches any of the given names (substring match).
function M.has(...)
  local n = detect()
  for _, t in ipairs({ ... }) do
    if n:find(t:lower(), 1, true) then return true end
  end
  return false
end

return M
