vim.pack.add({
  { src = "https://github.com/mfussenegger/nvim-dap" },
  { src = "https://github.com/nvim-neotest/nvim-nio" },
  { src = "https://github.com/rcarriga/nvim-dap-ui" },
  { src = "https://github.com/williamboman/mason.nvim" },
  { src = "https://github.com/jay-babu/mason-nvim-dap.nvim" },
})

local dap = require("dap")
local dapui = require("dapui")

dap.set_log_level("DEBUG")

vim.keymap.set("n", "<F8>", dap.continue, { desc = "Debug: Continue" })
vim.keymap.set("n", "<F10>", dap.step_over, { desc = "Debug: Step Over" })
vim.keymap.set("n", "<F11>", dap.step_into, { desc = "Debug: Step Into" })
vim.keymap.set("n", "<F12>", dap.step_out, { desc = "Debug: Step Out" })

-- <leader>b is the buffer group and <leader>d{motion} deletes to the black
-- hole, so breakpoints sit on F9 and the panes under <leader>D
vim.keymap.set("n", "<F9>", dap.toggle_breakpoint, { desc = "Debug: Toggle Breakpoint" })
vim.keymap.set("n", "<leader>B", function()
  dap.set_breakpoint(vim.fn.input("Breakpoint condition: "))
end, { desc = "Debug: Set Conditional Breakpoint" })

local function layout(name)
  return {
    elements = {
      { id = name },
    },
    enter = true,
    size = 40,
    position = "right",
  }
end

local name_to_layout = {
  repl = { layout = layout("repl"), index = 0 },
  stacks = { layout = layout("stacks"), index = 0 },
  scopes = { layout = layout("scopes"), index = 0 },
  console = { layout = layout("console"), index = 0 },
  watches = { layout = layout("watches"), index = 0 },
  breakpoints = { layout = layout("breakpoints"), index = 0 },
}

local layouts = {}
for name, config in pairs(name_to_layout) do
  table.insert(layouts, config.layout)
  name_to_layout[name].index = #layouts
end

local function toggle_debug_ui(name)
  dapui.close()
  local layout_config = name_to_layout[name]

  if layout_config == nil then
    error(string.format("bad name: %s", name))
  end

  local uis = vim.api.nvim_list_uis()[1]
  if uis ~= nil then
    layout_config.size = uis.width
  end

  pcall(dapui.toggle, layout_config.index)
end

vim.keymap.set("n", "<leader>Dr", function() toggle_debug_ui("repl") end, { desc = "Debug: toggle repl ui" })
vim.keymap.set("n", "<leader>Ds", function() toggle_debug_ui("stacks") end, { desc = "Debug: toggle stacks ui" })
vim.keymap.set("n", "<leader>Dw", function() toggle_debug_ui("watches") end, { desc = "Debug: toggle watches ui" })
vim.keymap.set("n", "<leader>Db", function() toggle_debug_ui("breakpoints") end, { desc = "Debug: toggle breakpoints ui" })
vim.keymap.set("n", "<leader>DS", function() toggle_debug_ui("scopes") end, { desc = "Debug: toggle scopes ui" })
vim.keymap.set("n", "<leader>Dc", function() toggle_debug_ui("console") end, { desc = "Debug: toggle console ui" })

local group = vim.api.nvim_create_augroup("DapGroup", { clear = true })

vim.api.nvim_create_autocmd("BufEnter", {
  group = group,
  pattern = "*dap-repl*",
  callback = function()
    vim.wo.wrap = true
  end,
})

-- Focus the pane that was just opened
local function navigate(args)
  local wid = nil
  for _, win_id in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_get_buf(win_id) == args.buf then
      wid = win_id
    end
  end

  if wid == nil then
    return
  end

  vim.schedule(function()
    if vim.api.nvim_win_is_valid(wid) then
      vim.api.nvim_set_current_win(wid)
    end
  end)
end

for _, name in ipairs({ "dap-repl", "DAP Watches" }) do
  vim.api.nvim_create_autocmd("BufWinEnter", {
    group = group,
    pattern = string.format("*%s*", name),
    callback = navigate,
  })
end

dapui.setup({
  layouts = layouts,
  enter = true,
})

dap.listeners.before.event_terminated.dapui_config = function()
  dapui.close()
end
dap.listeners.before.event_exited.dapui_config = function()
  dapui.close()
end

dap.listeners.after.event_output.dapui_config = function(_, body)
  if body.category == "console" then
    dapui.eval(body.output) -- Sends stdout/stderr to Console
  end
end

local function setup_adapters()
  require("mason-nvim-dap").setup({
    ensure_installed = {
      "delve",
    },
    automatic_installation = true,
    handlers = {
      function(config)
        require("mason-nvim-dap").default_setup(config)
      end,
      delve = function(config)
        table.insert(config.configurations, 1, {
          args = function() return vim.split(vim.fn.input("args> "), " ") end,
          type = "delve",
          name = "file",
          request = "launch",
          program = "${file}",
          outputMode = "remote",
        })
        table.insert(config.configurations, 1, {
          args = function() return vim.split(vim.fn.input("args> "), " ") end,
          type = "delve",
          name = "file args",
          request = "launch",
          program = "${file}",
          outputMode = "remote",
        })
        require("mason-nvim-dap").default_setup(config)
      end,
    },
  })
end

-- mason.setup() runs in lsp.lua, which loads after this file, and calling it
-- twice would prepend Mason's bin to PATH twice. Wait for it instead.
if vim.v.vim_did_enter == 1 then
  setup_adapters()
else
  vim.api.nvim_create_autocmd("VimEnter", {
    group = group,
    once = true,
    callback = setup_adapters,
  })
end
