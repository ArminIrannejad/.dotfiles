-- load the local checkout when there is one so edits to it show up on restart
local dev = vim.fs.normalize("~/personal/tarminal.nvim")
if vim.uv.fs_stat(dev) then
  vim.opt.runtimepath:prepend(dev)
else
  vim.pack.add({ "https://github.com/ArminIrannejad/tarminal.nvim" })
end
require("tarminal").setup({
  time_runs = true,
  clear_run = true,
  banner = true,
  follow_run = "focus",
  runners = {
    scala = "scala run",
  },
})

local tarminal = require("tarminal")

vim.keymap.set("n", "<leader>ts", tarminal.toggle, { desc = "Toggle terminal" })
vim.keymap.set("n", "<leader>ru", tarminal.run, { desc = "Run current file" })
vim.keymap.set("n", "<leader>re", tarminal.exec, { desc = "Run command" })
vim.keymap.set("x", "<leader>ri", tarminal.send_selection, { desc = "Send selection to REPL" })
vim.keymap.set("n", "<leader>rc", tarminal.send_cell, { desc = "Send cell to REPL" })

-- Terminal splits keep winfixwidth/winfixheight so auto-equalize on split/close
-- leaves them alone; an explicit <C-w>= should still include them.
vim.keymap.set("n", "<C-w>=", function()
  local saved = {}
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    saved[w] = { vim.wo[w].winfixwidth, vim.wo[w].winfixheight }
    vim.wo[w].winfixwidth, vim.wo[w].winfixheight = false, false
  end
  vim.cmd("wincmd =")
  for w, s in pairs(saved) do
    if vim.api.nvim_win_is_valid(w) then
      vim.wo[w].winfixwidth, vim.wo[w].winfixheight = s[1], s[2]
    end
  end
end, { desc = "Equalize all windows" })

vim.api.nvim_create_autocmd("FileType", {
  pattern = "tarminal",
  callback = function(args)
    vim.keymap.set("t", "<Esc><Esc>", [[<C-\><C-n>]], { buffer = args.buf })
    vim.keymap.set("n", "<CR>", tarminal.jump_to_error, { buffer = args.buf })
    vim.keymap.set("n", "]e", tarminal.next_error, { buffer = args.buf })
    vim.keymap.set("n", "[e", tarminal.prev_error, { buffer = args.buf })
    vim.keymap.set("n", "<C-q>", tarminal.errors_to_quickfix, { buffer = args.buf })
  end,
})
