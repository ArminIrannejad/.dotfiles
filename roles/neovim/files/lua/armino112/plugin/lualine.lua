vim.pack.add({
  { src = 'https://github.com/nvim-lualine/lualine.nvim' },
  { src = 'https://github.com/nvim-tree/nvim-web-devicons' },
})

local loader = require("lualine.utils.loader")

local function hl_color(group, attr)
  local h = vim.api.nvim_get_hl(0, { name = group, link = false })
  return h[attr] and string.format("#%06x", h[attr]) or nil
end

local function rgb_to_hsl(hex)
  local r = tonumber(hex:sub(2, 3), 16) / 255
  local g = tonumber(hex:sub(4, 5), 16) / 255
  local b = tonumber(hex:sub(6, 7), 16) / 255
  local max, min = math.max(r, g, b), math.min(r, g, b)
  local h, s, l = 0, 0, (max + min) / 2
  local d = max - min
  if d ~= 0 then
    s = l > 0.5 and d / (2 - max - min) or d / (max + min)
    if max == r then
      h = (g - b) / d + (g < b and 6 or 0)
    elseif max == g then
      h = (b - r) / d + 2
    else
      h = (r - g) / d + 4
    end
    h = h / 6
  end
  return h, s, l
end

local function hsl_to_rgb(h, s, l)
  local function hue(p, q, t)
    if t < 0 then t = t + 1 end
    if t > 1 then t = t - 1 end
    if t < 1 / 6 then return p + (q - p) * 6 * t end
    if t < 1 / 2 then return q end
    if t < 2 / 3 then return p + (q - p) * (2 / 3 - t) * 6 end
    return p
  end
  local r, g, b = l, l, l
  if s ~= 0 then
    local q = l < 0.5 and l * (1 + s) or l + s - l * s
    local p = 2 * l - q
    r = hue(p, q, h + 1 / 3)
    g = hue(p, q, h)
    b = hue(p, q, h - 1 / 3)
  end
  local function channel(x)
    return math.max(0, math.min(255, math.floor(x * 255 + 0.5)))
  end
  return string.format("#%02x%02x%02x", channel(r), channel(g), channel(b))
end

local mode_hue = {
  normal = 205,
  insert = 140,
  visual = 278,
  command = 45,
  replace = 0,
}

local mode_text_lightness = 0.12

local function apply_mode_palette(palette)
  local base = palette.normal and palette.normal.a and palette.normal.a.bg
  if type(base) ~= "string" or base:sub(1, 1) ~= "#" then
    return
  end
  local _, s, l = rgb_to_hsl(base)
  s = math.min(math.max(s, 0.55), 0.9)
  l = math.min(math.max(l, 0.6), 0.78)
  for name, hue in pairs(mode_hue) do
    local mode = palette[name]
    if mode and mode.a then
      local color = hsl_to_rgb(hue / 360, s, l)
      mode.a.bg = color
      mode.a.fg = hsl_to_rgb(hue / 360, s, mode_text_lightness)
      if mode.b then mode.b.fg = color end
    end
  end
end

local function section_bg()
  local normal = hl_color("Normal", "bg")
  local status = hl_color("StatusLine", "bg")
  if status and status ~= normal then
    local _, status_s = rgb_to_hsl(status)
    if status_s <= 0.4 then
      return status
    end
  end
  if not normal then
    return status
  end
  local h, s, l = rgb_to_hsl(normal)
  local delta = l < 0.5 and 0.06 or -0.06
  return hsl_to_rgb(h, s, math.max(0, math.min(1, l + delta)))
end

local function statusline_theme()
  local palette = loader.load_theme("auto")
  if vim.g.colors_name ~= "ayu" then
    apply_mode_palette(palette)
  end
  local transparent = vim.g.transparent_status
  local bg = section_bg()
  for _, mode in pairs(palette) do
    for section, colors in pairs(mode) do
      if section ~= "a" then
        if transparent then
          colors.bg = "NONE"
        elseif bg then
          colors.bg = bg
        end
      end
    end
  end
  return palette
end

-- Keep the root and the last few segments: ~/a/b/c/d/e -> ~/…/c/d/e
local function shorten_path(path)
  local tail = 3
  local slash = path:match("[^/](/+)$") and "/" or ""
  local parts = vim.split((path:gsub("([^/])/+$", "%1")), "/", { plain = true })
  if #parts <= tail + 1 then
    return path
  end
  local last = vim.list_slice(parts, #parts - tail + 1)
  return parts[1] .. "/…/" .. table.concat(last, "/") .. slash
end

local function shortened_filename()
  local name = vim.api.nvim_buf_get_name(0)
  -- fnamemodify leaves URI-style names alone, so oil:///home/me/abc/ never gets
  -- its ~ unless the scheme is taken off first.
  local scheme, rest = name:match("^(%a[%w+.-]*://)(.*)$")
  local path
  if scheme then
    path = shorten_path(vim.fn.fnamemodify(rest, ":~"))
    if scheme ~= "oil://" then
      path = scheme .. path
    end
  else
    path = shorten_path(vim.fn.expand("%:~:."))
  end
  if path == "" then
    return "[No Name]"
  end
  return (path:gsub("%%", "%%%%"))
end

-- lualine's built-in branch component re-resolves the repo from the focused
-- buffer on every BufEnter and re-reads .git/HEAD on every fs event, so
-- floats, special buffers and git writing HEAD mid-operation blank it out for
-- a redraw and it flickers. Track the branch of the working directory instead,
-- resolve it asynchronously, debounce HEAD changes and keep the last known
-- name when a lookup fails transiently.
local branch = { name = "", root = nil, watcher = nil, timer = nil, seq = 0 }

local function branch_lookup()
  branch.seq = branch.seq + 1
  local seq = branch.seq
  local cwd = vim.fn.getcwd()
  vim.system(
    { "git", "rev-parse", "--absolute-git-dir", "--abbrev-ref", "HEAD" },
    { cwd = cwd, text = true },
    vim.schedule_wrap(function(out)
      if seq ~= branch.seq then
        return
      end
      if out.code ~= 0 then
        -- Only clear when the directory is genuinely outside a repo; a failing
        -- lookup while git holds HEAD.lock keeps the previous name.
        if (out.stderr or ""):match("not a git repository") then
          branch.name, branch.root = "", nil
          if branch.watcher then branch.watcher:stop() end
          require("lualine").refresh({ place = { "statusline" } })
        end
        return
      end
      local lines = vim.split(vim.trim(out.stdout), "\n", { plain = true })
      local git_dir, name = lines[1], lines[2]
      if name == "HEAD" then
        local sha = vim.system({ "git", "rev-parse", "--short", "HEAD" }, { cwd = cwd, text = true }):wait()
        name = sha.code == 0 and vim.trim(sha.stdout) or branch.name
      end
      if git_dir ~= branch.root then
        branch.root = git_dir
        branch.watch(git_dir)
      end
      if name ~= branch.name then
        branch.name = name
        require("lualine").refresh({ place = { "statusline" } })
      end
    end)
  )
end

local function branch_schedule(delay)
  branch.timer = branch.timer or vim.uv.new_timer()
  branch.timer:stop()
  branch.timer:start(delay or 150, 0, vim.schedule_wrap(branch_lookup))
end

-- Watch the git dir rather than the HEAD file: git replaces HEAD by renaming
-- HEAD.lock over it, which would orphan a watcher on the file's inode.
function branch.watch(git_dir)
  branch.watcher = branch.watcher or vim.uv.new_fs_event()
  branch.watcher:stop()
  branch.watcher:start(git_dir, {}, function(err, filename)
    if not err and (filename == "HEAD" or filename == "reftable") then
      branch_schedule()
    end
  end)
end

vim.api.nvim_create_autocmd({ "VimEnter", "DirChanged", "FocusGained" }, {
  group = vim.api.nvim_create_augroup("user_lualine_branch", { clear = true }),
  callback = function() branch_schedule(0) end,
})
branch_schedule(0)

local function stable_branch()
  return branch.name
end

local default_separators = require("lualine").get_config().options.section_separators

local function setup_lualine()
  local separators = vim.g.transparent_status and { left = "", right = "" } or default_separators
  require("lualine").setup({
    options = {
      theme = statusline_theme,
      globalstatus = true,
      section_separators = separators,
    },
    sections = {
      lualine_b = {
        { stable_branch, icon = "\u{e0a0}" },
        "diff",
        "diagnostics",
      },
      lualine_c = {
        shortened_filename,
      },
      lualine_x = {
        "encoding",
        "fileformat",
        "filetype",
      },
    },
  })
end

setup_lualine()

vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("user_lualine", { clear = true }),
  callback = setup_lualine,
})
