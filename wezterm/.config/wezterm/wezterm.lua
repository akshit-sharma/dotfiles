local wezterm = require 'wezterm'

local function get_current_theme()
  local home = wezterm.home_dir
  local theme_file = home .. "/.config/theme/current"

  if wezterm.add_to_config_reload_watch_list then
    wezterm.add_to_config_reload_watch_list(theme_file)
  end

  local f = io.open(theme_file, "r")
  if f then
    local content = f:read("*all"):gsub("%s+", "")
    f:close()
    if content == "light" or content == "dark" then
      return content
    end
  end

  if wezterm.gui and wezterm.gui.get_appearance():find("Dark") then
    return "dark"
  end
  return "dark"
end

local is_dark = (get_current_theme() == "dark")
local active_scheme = is_dark and "Catppuccin Frappe" or "Catppuccin Latte"
local tab_bg = is_dark and "#282a36" or "#e6e9ef"
local titlebar_active = is_dark and "#44475a" or "#bcc0cc"
local titlebar_inactive = is_dark and "#282a36" or "#dce0e8"

local function tab_color(tab_info)
  local domain = tab_info.active_pane.domain_name
  local title = tab_info.active_pane.title or ""
  if is_dark then
    if string.sub(domain, 1, 4) == "SSH:" then
      return "#f5bde6"
    elseif title:match("^ssh:") then
      return "#c5518b"
    elseif tab_info.active_pane.domain_name == "unix" then
      return "#a6da95"
    else
      return "#b7bdf8"
    end
  else
    if string.sub(domain, 1, 4) == "SSH:" then
      return "#ea76cb"
    elseif title:match("^ssh:") then
      return "#8839ef"
    elseif tab_info.active_pane.domain_name == "unix" then
      return "#40a02b"
    else
      return "#1e66f5"
    end
  end
end

local function get_clean_title(pane)
  local home = wezterm.home_dir
  local cwd_uri = pane.title or ""
  local is_remote = pane.domain_name and pane.domain_name ~= "local"

  local ssh_target = cwd_uri:match("^ssh:([^%s]+)")
  if ssh_target then
    return ssh_target
  end

  -- Parse the URI: "file://user@host:/path"
  local before_cwd = cwd_uri:match("^(.-):") or ""
  local after_cwd = cwd_uri:match(":(.*)$") or ""

  -- Remove username@ if present
  before_cwd = before_cwd:gsub("^[^@]+@", "")

  -- Normalize path
  after_cwd = after_cwd:gsub("^" .. home, "~")

  -- Make title compact
  if after_cwd:find("^~/Projects") then
    local suffix = after_cwd:match("^~/Projects/?(.*)")
    after_cwd = suffix ~= "" and suffix or "Projects"
  else
    after_cwd = after_cwd:match("([^/]+)/?$") or after_cwd
  end

  -- Handle domain name
  if is_remote then
    before_cwd = pane.domain_name:gsub("^SSH:", "")
  else
    before_cwd = before_cwd:gsub("^" .. wezterm.hostname(), "")
  end

  -- Combine cleaned parts
  local title = ""
  if before_cwd ~= "" and after_cwd ~= "" then
    title = before_cwd .. ":" .. after_cwd
  elseif before_cwd ~= "" then
    title = before_cwd
  elseif after_cwd ~= "" then
    title = after_cwd
  end
  return title
end

local function local_path_from_uri(uri)
  if not uri then
    return wezterm.home_dir
  end

  -- Match paths like "file:///home/akshit" or "ssh://user@host/home/akshit"
  local path = uri:match("://[^/]+(/.*)") or uri:match("file://(/.*)")

  if path and wezterm.run_child_process({"test", "-d", path}) == 0 then
    return path
  else
    return wezterm.home_dir
  end
end

wezterm.on("format-tab-title", function(tab)
  local title = get_clean_title(tab.active_pane)

  local prefix_title = ""
  if tab.is_active then
    prefix_title = "> "
  else
    prefix_title = "  "
  end

  local suffix_title = ""
  if tab.is_active then
    suffix_title = " <"
  else
    suffix_title = "  "
  end

  return wezterm.format({
    { Attribute = { Intensity = tab.is_active and "Bold" or "Normal" } },
    { Foreground = { Color = tab_color and tab_color(tab) or "#ffffff" } },
    { Background = { Color = tab_bg } },
    { Text =  prefix_title .. (tab.tab_index + 1) .. ":" .. title .. suffix_title },
  })
end)

return {
  -- GENERAL
  enable_csi_u_key_encoding = true,
  audible_bell = "Disabled",
  scrollback_lines = 100000,
  selection_word_boundary = " \t\n{}[]()\"'`.,;:!?",
  enable_wayland = true,

  -- FONT
  font = wezterm.font("JetBrainsMono Nerd Font"),
  font_size = 10,
  harfbuzz_features = {"calt=1", "clig=1", "liga=1"},  -- ligatures

  ssh_domains = wezterm.default_ssh_domains(),

  -- COLORS
  color_scheme = active_scheme,

  -- TAB TITLE FORMAT
  enable_tab_bar = true,
  hide_tab_bar_if_only_one_tab = true,
  tab_max_width = 64,
  use_fancy_tab_bar = false,
  tab_bar_at_bottom = true,
  window_frame = {
    active_titlebar_bg = titlebar_active,
    inactive_titlebar_bg = titlebar_inactive,
  },
  tab_bar_style = {
    new_tab = wezterm.format({
      {Text=" + "}
    }),
  },

  -- SHORTCUTS
  disable_default_key_bindings = true,

  keys = {

    -- shift + space and backspace remains the same
    {key=" ", mods="SHIFT", action=wezterm.action.SendKey{key="Space"}},
    {key="Backspace", mods="SHIFT", action=wezterm.action.SendKey{key="Backspace"}},

    -- Tabs
    {key="t", mods="CTRL|SHIFT", action=wezterm.action.SpawnTab("CurrentPaneDomain")},
    {key="q", mods="CTRL|SHIFT", action=wezterm.action.CloseCurrentTab{confirm=true}},
    {key="d", mods="CTRL|SHIFT", action=wezterm.action.DetachDomain("CurrentPaneDomain")},

    -- Font size
    {key="=", mods="CTRL|SHIFT", action="IncreaseFontSize"},
    {key="-", mods="CTRL|SHIFT", action="DecreaseFontSize"},
    {key="0", mods="CTRL", action="ResetFontSize"},

    {key="x", mods="CTRL|SHIFT", action=wezterm.action.ActivateCopyMode},

    -- Copy/Paste
    {key="c", mods="CTRL|SHIFT", action=wezterm.action.CopyTo("Clipboard")},
    {key="v", mods="CTRL|SHIFT", action=wezterm.action.PasteFrom("Clipboard")},

    -- Pane splits
    {key="\"", mods="CTRL|SHIFT", action=wezterm.action.SplitHorizontal{domain="CurrentPaneDomain"}},
    {key="%", mods="CTRL|SHIFT", action=wezterm.action.SplitVertical{domain="CurrentPaneDomain"}},

    -- Search/Scrollback
    {key="f", mods="CTRL|SHIFT", action=wezterm.action.Search{CaseInSensitiveString=""}},
    {key="/", mods="CTRL|SHIFT", action=wezterm.action.ActivateCopyMode},

    {
      key = "t",
      mods = "CTRL|SHIFT",
      action = wezterm.action.SpawnCommandInNewTab {
        cwd = wezterm.home_dir,
        domain = { DomainName = "local" },
      },
    },
    { key = "p", mods = "CTRL|SHIFT", action = wezterm.action.ScrollToPrompt(-1), },
    { key = "n", mods = "CTRL|SHIFT", action = wezterm.action.ScrollToPrompt(1), },
    {
      key = "l",
      mods = "CTRL|SHIFT",
      action = wezterm.action.QuickSelectArgs {
        patterns = { 'https?://\\S+(?:\\n\\s*\\S+)*' },
      },
    },

    -- Tab switching
    {key="1", mods="CTRL|ALT", action=wezterm.action.ActivateTab(0)},
    {key="2", mods="CTRL|ALT", action=wezterm.action.ActivateTab(1)},
    {key="3", mods="CTRL|ALT", action=wezterm.action.ActivateTab(2)},
    {key="4", mods="CTRL|ALT", action=wezterm.action.ActivateTab(3)},
    {key="5", mods="CTRL|ALT", action=wezterm.action.ActivateTab(4)},
    {key="6", mods="CTRL|ALT", action=wezterm.action.ActivateTab(5)},
    {key="7", mods="CTRL|ALT", action=wezterm.action.ActivateTab(6)},
    {key="8", mods="CTRL|ALT", action=wezterm.action.ActivateTab(7)},
    {key="9", mods="CTRL|ALT", action=wezterm.action.ActivateTab(8)},

    -- CSI-U (manual)
    {key="1", mods="CTRL", action=wezterm.action.SendString("\x1b[49;5u")},
    {key="2", mods="CTRL", action=wezterm.action.SendString("\x1b[50;5u")},
    {key="3", mods="CTRL", action=wezterm.action.SendString("\x1b[51;5u")},
    {key="4", mods="CTRL", action=wezterm.action.SendString("\x1b[52;5u")},
    {key="5", mods="CTRL", action=wezterm.action.SendString("\x1b[53;5u")},
    {key="6", mods="CTRL", action=wezterm.action.SendString("\x1b[54;5u")},
    {key="7", mods="CTRL", action=wezterm.action.SendString("\x1b[55;5u")},
    {key="8", mods="CTRL", action=wezterm.action.SendString("\x1b[56;5u")},

    -- C-m is ENTER
    { key="M", mods="CTRL", action=wezterm.action.SendKey { key = 'Enter' } },

    -- Send traditional escape sequences for fzf navigation (bypasses CSI-u)
    { key="u", mods="ALT", action=wezterm.action.SendString("\x1bu") },
    { key="d", mods="ALT", action=wezterm.action.SendString("\x1bd") },
    { key="g", mods="ALT", action=wezterm.action.SendString("\x1bg") },
    { key="G", mods="ALT|SHIFT", action=wezterm.action.SendString("\x1bG") },
    { key="p", mods="ALT", action=wezterm.action.SendString("\x1bp") },
    { key="n", mods="ALT", action=wezterm.action.SendString("\x1bn") },
  },

  key_tables = {
    copy_mode = wezterm.gui.default_key_tables().copy_mode
  },

  mouse_bindings = {
    {
      event = { Down = { streak = 1, button = "Left" } },
      mods = "NONE",
      action = wezterm.action.SelectTextAtMouseCursor("Cell"),
    },
    {
      event = { Drag = { streak = 1, button = "Left" } },
      mods = "NONE",
      action = wezterm.action.ExtendSelectionToMouseCursor("Cell"),
    },
    {
      event = { Up = { streak = 1, button = "Left" } },
      mods = "NONE",
      action = wezterm.action.CompleteSelection("ClipboardAndPrimarySelection"),
    },
  },

}
