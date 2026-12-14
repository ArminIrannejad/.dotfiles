local ns = vim.api.nvim_create_namespace("nvim.multicursor")

vim.keymap.set("n", "<Esc>", function()
  if #vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, { limit = 1 }) > 0 then
    vim.api.nvim_buf_clear_namespace(0, ns, 0, -1)
  end
end, { desc = "Clear multicursors" })

local function set_hl()
  vim.api.nvim_set_hl(0, "MCursor", { bg = "#ff2222", fg = "#1e1e1e" })
  vim.api.nvim_set_hl(0, "MCursorVisual", { bg = "#ff2222", fg = "#1e1e1e" })
end

set_hl()
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("multicursor_highlights", { clear = true }),
  callback = set_hl,
})
