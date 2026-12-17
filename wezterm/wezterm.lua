-- WezTerm config — used by WezTerm on Windows (the only place it runs).
-- Windows loads this file straight out of WSL: the Windows user env var
-- WEZTERM_CONFIG_FILE points at
--   \\wsl.localhost\Ubuntu\home\prath\coding\dotfiles\wezterm\wezterm.lua
-- so there is no separate Windows copy to keep in sync.

-- Pull in the wezterm API
local wezterm = require("wezterm")
local act = wezterm.action
local is_mac = wezterm.target_triple:find("darwin") ~= nil
local is_windows = wezterm.target_triple:find("windows") ~= nil
-- local mux = wezterm.mux

local config = wezterm.config_builder()
-- local gpus = wezterm.gui.enumerate_gpus()
-- config.webgpu_preferred_adapter = gpus[1]
-- config.front_end = "WebGpu"

-- Open straight into WSL (the domain only exists on Windows)
if is_windows then
  config.default_domain = "WSL:Ubuntu"
end

config.front_end = "OpenGL"
config.max_fps = 144
config.default_cursor_style = "BlinkingBlock"
config.animation_fps = 1
config.cursor_blink_rate = 500
config.term = "xterm-256color" -- Set the terminal type
config.enable_kitty_graphics = true -- image.nvim / molten plot output in nvim

config.font = wezterm.font("GohuFont uni14 Nerd Font")
-- config.font = wezterm.font("Monocraft Nerd Font")
-- config.font = wezterm.font("FiraCode Nerd Font Mono")
-- config.font = wezterm.font("JetBrains Mono Regular")
-- config.font = wezterm.font("Menlo Regular")
-- config.font = wezterm.font("Hasklig")
-- config.font = wezterm.font("Monoid Retina")
-- config.font = wezterm.font("InputMonoNarrow")
-- config.font = wezterm.font("mononoki Regular")
-- config.font = wezterm.font("Iosevka")
-- config.font = wezterm.font("M+ 1m")
-- config.font = wezterm.font("Hack Regular")

config.cell_width = 0.9

config.window_background_opacity = 0.75
config.prefer_egl = true
config.font_size = 16.0

config.window_padding = {
  left = 0,
  right = 0,
  top = 0,
  bottom = 0,
}

-- never prompt when closing a window
config.window_close_confirmation = "NeverPrompt"

-- tabs
config.hide_tab_bar_if_only_one_tab = false
config.use_fancy_tab_bar = false
config.tab_bar_at_bottom = true
config.show_tab_index_in_tab_bar = true
config.tab_max_width = 32

-- config.inactive_pane_hsb = {
-- 	saturation = 0.0,
-- 	brightness = 1.0,
-- }

-- This is where you actually apply your config choices
--

-- Theme list — cycle through with Ctrl+Shift+Alt+E / Ctrl+Shift+Alt+R
local themes = {
  "Cloud (terminal.sexy)",
  "Catppuccin Mocha",
  "Tokyo Night",
  "Kanagawa (Gogh)",
  "Gruvbox dark, medium (base16)",
  "Everforest Dark Hard (Gogh)",
  "Solarized Dark (Gogh)",
  "rose-pine",
  "Dracula",
  "Nord (Gogh)",
  "Zenburn",
}

-- Font list — cycle through with Ctrl+Shift+Alt+F / Ctrl+Shift+Alt+G
local fonts = {
  "GohuFont uni14 Nerd Font",
  "JetBrains Mono Regular",
  "FiraCode Nerd Font Mono",
  "Monocraft Nerd Font",
  "Hack Regular",
  "mononoki Regular",
  "Iosevka",
}

local function current_theme_index(overrides)
  local current = overrides.color_scheme or config.color_scheme
  for i, name in ipairs(themes) do
    if name == current then
      return i
    end
  end
  return 1
end

local function current_font_index(overrides)
  local current_font = overrides._font_name or fonts[1]
  for i, name in ipairs(fonts) do
    if name == current_font then
      return i
    end
  end
  return 1
end

wezterm.on("cycle-theme-next", function(window, pane)
  local overrides = window:get_config_overrides() or {}
  local idx = current_theme_index(overrides) % #themes + 1
  overrides.color_scheme = themes[idx]
  window:set_config_overrides(overrides)
  window:toast_notification("wezterm", "Theme: " .. themes[idx], nil, 2000)
end)

wezterm.on("cycle-theme-prev", function(window, pane)
  local overrides = window:get_config_overrides() or {}
  local idx = current_theme_index(overrides)
  idx = idx - 1
  if idx < 1 then
    idx = #themes
  end
  overrides.color_scheme = themes[idx]
  window:set_config_overrides(overrides)
  window:toast_notification("wezterm", "Theme: " .. themes[idx], nil, 2000)
end)

wezterm.on("cycle-font-next", function(window, pane)
  local overrides = window:get_config_overrides() or {}
  local idx = current_font_index(overrides) % #fonts + 1
  overrides.font = wezterm.font(fonts[idx])
  overrides._font_name = fonts[idx]
  window:set_config_overrides(overrides)
  window:toast_notification("wezterm", "Font: " .. fonts[idx], nil, 2000)
end)

wezterm.on("cycle-font-prev", function(window, pane)
  local overrides = window:get_config_overrides() or {}
  local idx = current_font_index(overrides)
  idx = idx - 1
  if idx < 1 then
    idx = #fonts
  end
  overrides.font = wezterm.font(fonts[idx])
  overrides._font_name = fonts[idx]
  window:set_config_overrides(overrides)
  window:toast_notification("wezterm", "Font: " .. fonts[idx], nil, 2000)
end)

-- keymaps
-- Step the background opacity by `delta`, clamped to [0.1, 1.0]
local function adjust_opacity(delta)
  return wezterm.action_callback(function(window, _)
    local overrides = window:get_config_overrides() or {}
    -- No override yet on first press: start from the configured default
    local current = overrides.window_background_opacity or config.window_background_opacity or 1.0
    -- Round to one decimal so repeated steps don't drift (0.75 -> 0.8 -> 0.9 ...)
    local next_value = math.floor((current + delta) * 10 + 0.5) / 10
    overrides.window_background_opacity = math.max(0.1, math.min(1.0, next_value))
    window:set_config_overrides(overrides)
  end)
end

config.keys = {
  -- Newline in Claude Code / other TUIs: send ESC+Enter (meta-Enter).
  -- Also overrides WezTerm's default Alt+Enter = ToggleFullScreen.
  { key = "Enter", mods = "SHIFT", action = act.SendString("\x1b\r") },
  { key = "Enter", mods = "ALT", action = act.SendString("\x1b\r") },
  -- Theme cycling
  { key = "E", mods = "CTRL|SHIFT|ALT", action = wezterm.action.EmitEvent("cycle-theme-next") },
  { key = "R", mods = "CTRL|SHIFT|ALT", action = wezterm.action.EmitEvent("cycle-theme-prev") },
  -- Font cycling
  { key = "F", mods = "CTRL|SHIFT|ALT", action = wezterm.action.EmitEvent("cycle-font-next") },
  { key = "G", mods = "CTRL|SHIFT|ALT", action = wezterm.action.EmitEvent("cycle-font-prev") },
  -- Pane: split
  {
    key = [[\]],
    mods = "CTRL|SHIFT|ALT",
    action = act.SplitPane({ direction = "Right", size = { Percent = 50 } }),
  },
  {
    key = "-",
    mods = "CTRL|SHIFT|ALT",
    action = act.SplitPane({ direction = "Down", size = { Percent = 50 } }),
  },
  -- Pane: navigate (hjkl)
  { key = "h", mods = "CTRL|SHIFT", action = act.ActivatePaneDirection("Left") },
  { key = "j", mods = "CTRL|SHIFT", action = act.ActivatePaneDirection("Down") },
  { key = "k", mods = "CTRL|SHIFT", action = act.ActivatePaneDirection("Up") },
  { key = "l", mods = "CTRL|SHIFT", action = act.ActivatePaneDirection("Right") },
  -- Pane: resize (arrows)
  { key = "LeftArrow", mods = "CTRL|SHIFT", action = act.AdjustPaneSize({ "Left", 5 }) },
  { key = "DownArrow", mods = "CTRL|SHIFT", action = act.AdjustPaneSize({ "Down", 5 }) },
  { key = "UpArrow", mods = "CTRL|SHIFT", action = act.AdjustPaneSize({ "Up", 5 }) },
  { key = "RightArrow", mods = "CTRL|SHIFT", action = act.AdjustPaneSize({ "Right", 5 }) },
  -- Pane: misc
  { key = "x", mods = "CTRL|SHIFT|ALT", action = act.CloseCurrentPane({ confirm = false }) },
  { key = "z", mods = "CTRL|SHIFT|ALT", action = act.TogglePaneZoomState },
  { key = "9", mods = "CTRL", action = act.PaneSelect },
  { key = "L", mods = "CTRL", action = act.ShowDebugOverlay },
  -- Opacity: Ctrl+Shift+Alt+O = +10%, Ctrl+Shift+Alt+I = -10%
  -- (Win+Ctrl+O is Windows' On-Screen Keyboard)
  { key = "O", mods = "CTRL|SHIFT|ALT", action = adjust_opacity(0.1) },
  { key = "I", mods = "CTRL|SHIFT|ALT", action = adjust_opacity(-0.1) },
  -- Tab management (Win+Ctrl)
  {
    key = "t",
    mods = "SUPER|CTRL",
    action = act.SpawnCommandInNewTab({ cwd = "/home/prath", domain = "CurrentPaneDomain" }),
  },
  { key = "w", mods = "SUPER|CTRL", action = act.CloseCurrentTab({ confirm = false }) },
  { key = "h", mods = "SUPER|CTRL", action = act.ActivateTabRelative(-1) },
  { key = "l", mods = "SUPER|CTRL", action = act.ActivateTabRelative(1) },
  -- Reorder the active tab left / right (Win+Shift+[ / ])
  { key = "[", mods = "SUPER|SHIFT", action = act.MoveTabRelative(-1) },
  { key = "]", mods = "SUPER|SHIFT", action = act.MoveTabRelative(1) },
  -- Jump to tab by number (Win+Ctrl+1-9)
  { key = "1", mods = "SUPER|CTRL", action = act.ActivateTab(0) },
  { key = "2", mods = "SUPER|CTRL", action = act.ActivateTab(1) },
  { key = "3", mods = "SUPER|CTRL", action = act.ActivateTab(2) },
  { key = "4", mods = "SUPER|CTRL", action = act.ActivateTab(3) },
  { key = "5", mods = "SUPER|CTRL", action = act.ActivateTab(4) },
  { key = "6", mods = "SUPER|CTRL", action = act.ActivateTab(5) },
  { key = "7", mods = "SUPER|CTRL", action = act.ActivateTab(6) },
  { key = "8", mods = "SUPER|CTRL", action = act.ActivateTab(7) },
  { key = "9", mods = "SUPER|CTRL", action = act.ActivateTab(-1) },
}

-- For example, changing the color scheme:
config.color_scheme = "Cloud (terminal.sexy)"
config.colors = {
  -- background = '#3b224c',
  -- background = "#181616", -- vague.nvim bg
  -- background = "#080808", -- almost black
  background = "#0c0b0f", -- dark purple
  -- background = "#020202", -- dark purple
  -- background = "#17151c", -- brighter purple
  -- background = "#16141a",
  -- background = "#0e0e12", -- bright washed lavendar
  -- background = 'rgba(59, 34, 76, 100%)',
  cursor_border = "#bea3c7",
  -- cursor_fg = "#281733",
  cursor_bg = "#bea3c7",
  -- selection_fg = '#281733',

  tab_bar = {
    background = "#0c0b0f",
    -- background = "rgba(0, 0, 0, 0%)",
    active_tab = {
      bg_color = "#0c0b0f",
      fg_color = "#bea3c7",
      intensity = "Normal",
      underline = "None",
      italic = false,
      strikethrough = false,
    },
    inactive_tab = {
      bg_color = "#0c0b0f",
      fg_color = "#f8f2f5",
      intensity = "Normal",
      underline = "None",
      italic = false,
      strikethrough = false,
    },

    new_tab = {
      -- bg_color = "rgba(59, 34, 76, 50%)",
      bg_color = "#0c0b0f",
      fg_color = "white",
    },
  },
}

config.window_frame = {
  font = wezterm.font({ family = "GohuFont uni14 Nerd Font", weight = "Regular" }),
  active_titlebar_bg = "#0c0b0f",
  -- active_titlebar_bg = "#181616",
}

-- config.window_decorations = "INTEGRATED_BUTTONS | RESIZE"
-- config.window_decorations = "NONE | RESIZE"
-- config.default_prog = { "powershell.exe", "-NoLogo" }
config.initial_cols = 80

-- config.window_background_image = "C:/dev/misc/berk.png"
-- config.window_background_image_hsb = {
-- 	brightness = 0.1,
-- }

-- wezterm.on("gui-startup", function(cmd)
-- 	local args = {}
-- 	if cmd then
-- 		args = cmd.args
-- 	end
--
-- 	local tab, pane, window = mux.spawn_window(cmd or {})
-- 	-- window:gui_window():maximize()
-- 	-- window:gui_window():set_position(0, 0)
-- end)

-- and finally, return the configuration to wezterm

-- macOS: translate Cmd+<key> into the Ctrl byte nvim already maps, so
-- "app-style" shortcuts use Cmd on Mac while the nvim config stays on Ctrl
-- (and on Windows Ctrl reaches nvim directly, so no WezTerm change is needed).
-- Vim's own Ctrl motions are unaffected.
if is_mac then
  local cmd_to_ctrl = { "s" } -- add more letters here as needed
  for _, k in ipairs(cmd_to_ctrl) do
    table.insert(config.keys, {
      key = k,
      mods = "CMD",
      action = act.SendKey({ key = k, mods = "CTRL" }),
    })
  end
end

return config
