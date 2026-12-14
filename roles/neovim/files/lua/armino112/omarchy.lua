local M = {}

local state_home = vim.env.XDG_STATE_HOME or vim.fs.joinpath(vim.env.HOME, ".local/state")
local current_dir = vim.fs.joinpath(state_home, "omarchy/current")
M.theme_dir = vim.fs.joinpath(current_dir, "theme")

local spec_file = vim.fs.joinpath(M.theme_dir, "neovim.lua")

function M.available()
  return vim.uv.fs_stat(spec_file) ~= nil
end

function M.background()
  local f = io.open(vim.fs.joinpath(M.theme_dir, "colors.toml"))
  if not f then
    return nil
  end
  local bg
  for line in f:lines() do
    bg = line:match('^%s*background%s*=%s*"(#%x+)"')
    if bg then
      break
    end
  end
  f:close()
  return bg
end

local function list(value)
  if type(value) == "table" then
    return value
  end
  return value == nil and {} or { value }
end

local function collect(spec, plugins, lazyvim)
  if type(spec) == "string" then
    spec = { spec }
  end
  if type(spec) ~= "table" then
    return
  end
  if type(spec[1]) ~= "string" and not spec.dir then
    for _, s in ipairs(spec) do
      collect(s, plugins, lazyvim)
    end
    return
  end
  if spec[1] == "LazyVim/LazyVim" then
    table.insert(lazyvim, spec)
    return
  end
  for _, dep in ipairs(list(spec.dependencies)) do
    collect(dep, plugins, lazyvim)
  end
  table.insert(plugins, spec)
end

local function plugin_name(spec)
  return spec.name or ((spec.dir or spec.url or spec[1]):match("([^/]+)/*$"):gsub("%.git$", ""))
end

local function plugin_src(spec)
  local src = spec.url or spec[1]
  return src:match("^%a+://") and src or src:match("^git@") and src or "https://github.com/" .. src
end

local function modules(path)
  local mods = {}
  if path and vim.uv.fs_stat(vim.fs.joinpath(path, "lua")) then
    for name, kind in vim.fs.dir(vim.fs.joinpath(path, "lua")) do
      local mod = kind == "directory" and name or name:match("^(.+)%.lua$")
      if mod then
        table.insert(mods, mod)
      end
    end
  end
  return mods
end

local function main_module(spec, mods)
  if spec.main then
    return spec.main
  end
  if #mods == 1 then
    return mods[1]
  end
  local function norm(s)
    s = s:lower():gsub("^n?vim[%-_.]", ""):gsub("[%-_.]neovim$", ""):gsub("[%-_.]n?vim$", ""):gsub("[%-_.]", "")
    return s
  end
  local want = norm(plugin_name(spec))
  for _, mod in ipairs(mods) do
    if norm(mod) == want then
      return mod
    end
  end
end

local function unload(mods)
  for name in pairs(package.loaded) do
    for _, mod in ipairs(mods) do
      if name == mod or vim.startswith(name, mod .. ".") then
        package.loaded[name] = nil
      end
    end
  end
end

local function plugin_path(spec)
  if spec.dir then
    return vim.fs.normalize(spec.dir)
  end
  local found = vim.pack.get({ plugin_name(spec) }, { info = false })[1]
  return found and found.path
end

function M.apply()
  local ok, spec = pcall(dofile, spec_file)
  if not ok then
    error("omarchy: cannot read " .. spec_file .. ": " .. tostring(spec), 0)
  end

  local plugins, lazyvim = {}, {}
  collect(spec, plugins, lazyvim)

  local colorscheme
  for _, s in ipairs(lazyvim) do
    local opts = type(s.opts) == "function" and s.opts(s, {}) or s.opts or {}
    colorscheme = opts.colorscheme or colorscheme
  end

  local packs = {}
  for _, p in ipairs(plugins) do
    if p.dir then
      vim.opt.runtimepath:prepend(vim.fs.normalize(p.dir))
    else
      table.insert(packs, {
        src = plugin_src(p),
        name = plugin_name(p),
        version = p.branch or p.tag or p.commit,
      })
    end
  end
  if #packs > 0 then
    vim.pack.add(packs, { confirm = false })
  end

  vim.g.colors_name = nil
  vim.cmd("highlight clear")
  vim.o.background = "dark"

  for _, p in ipairs(plugins) do
    local mods = modules(plugin_path(p))
    unload(mods)
    local opts = type(p.opts) == "function" and p.opts(p, {}) or p.opts or {}
    if type(p.config) == "function" then
      p.config(p, opts)
    elseif p.opts ~= nil or p.config == true then
      local main = main_module(p, mods)
      if main then
        require(main).setup(opts)
      end
    end
  end

  if type(colorscheme) == "function" then
    colorscheme()
  elseif not colorscheme then
    if not vim.g.colors_name then
      error("omarchy: " .. spec_file .. " names no colorscheme", 0)
    end
  else
    local file = vim.api.nvim_get_runtime_file("colors/" .. colorscheme .. ".vim", false)[1]
      or vim.api.nvim_get_runtime_file("colors/" .. colorscheme .. ".lua", false)[1]
    if not file then
      error("omarchy: colorscheme " .. colorscheme .. " not found", 0)
    end
    vim.cmd.source(vim.fn.fnameescape(file))
  end
  vim.g.colors_name = "omarchy"
end

function M.watch()
  if M.watcher or not M.available() then
    return
  end
  local timer = assert(vim.uv.new_timer())
  M.watcher = assert(vim.uv.new_fs_event())
  M.watcher:start(current_dir, {}, function(err, file)
    if err or (file ~= "theme" and file ~= "theme.name") then
      return
    end
    timer:start(200, 0, vim.schedule_wrap(function()
      if vim.g.colors_name == "omarchy" and M.available() then
        local ok, msg = pcall(vim.cmd.colorscheme, "omarchy")
        if not ok then
          vim.notify(msg, vim.log.levels.WARN)
        end
      end
    end))
  end)
end

return M
