-- lua/core/theme.lua
local M = {}

local uv = vim.uv or vim.loop
local theme_file = vim.fn.expand("~/.config/theme/current")
local fs_event = nil

function M.get_theme_from_file()
  local f = io.open(theme_file, "r")
  if f then
    local content = f:read("*all"):gsub("%s+", "")
    f:close()
    if content == "light" or content == "dark" then
      return content
    end
  end
  return nil
end

function M.apply(theme)
  if theme ~= "light" and theme ~= "dark" then
    return
  end

  if vim.o.background ~= theme then
    vim.o.background = theme
  end

  -- Refresh custom highlights
  local ok, highlights = pcall(require, "ui.highlights")
  if ok and highlights.setup then
    highlights.setup()
  end
end

function M.toggle()
  local toggle_cmd = vim.fn.expand("~/.local/bin/theme-toggle")
  if vim.fn.executable(toggle_cmd) == 1 then
    vim.fn.jobstart({ toggle_cmd, "toggle" }, { detach = true })
  else
    local next_theme = (vim.o.background == "dark") and "light" or "dark"
    M.apply(next_theme)
  end
end

local function start_watcher()
  if fs_event then
    return
  end

  -- Ensure directory exists
  local theme_dir = vim.fn.expand("~/.config/theme")
  if vim.fn.isdirectory(theme_dir) == 0 then
    vim.fn.mkdir(theme_dir, "p")
  end

  fs_event = uv.new_fs_event()
  if fs_event then
    fs_event:start(theme_dir, {}, vim.schedule_wrap(function(err, filename, events)
      if err then
        return
      end
      if filename == "current" or filename == "mode" or filename == nil then
        local current = M.get_theme_from_file()
        if current then
          M.apply(current)
        end
      end
    end))
  end
end

function M.setup()
  -- Apply initial theme
  local saved_theme = M.get_theme_from_file()
  if saved_theme then
    vim.o.background = saved_theme
  end

  -- Start real-time filesystem watcher
  start_watcher()

  -- User commands & keymaps
  vim.api.nvim_create_user_command("ToggleTheme", function()
    M.toggle()
  end, { desc = "Toggle Light / Dark theme system-wide" })

  vim.keymap.set("n", "<leader>tt", function()
    M.toggle()
  end, { desc = "Theme: Toggle Light/Dark Mode" })
end

return M
