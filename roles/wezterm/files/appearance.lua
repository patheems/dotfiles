-- Appearance and visual settings
local wezterm = require 'wezterm'
local M = {}

function M.apply_to_config(config)
  -- Color scheme
  config.color_scheme = 'Catppuccin Macchiato'

  config.adjust_window_size_when_changing_font_size = false
  config.animation_fps = 30
  config.default_cursor_style = "SteadyBar"
  config.freetype_load_target = "Light"
  config.freetype_render_target = "HorizontalLcd"  -- Better font rendering
  config.max_fps = 240
  config.native_macos_fullscreen_mode = false -- Smoother resizing on MacOS 
  config.prefer_egl = true
  config.window_background_opacity = 0.98

  config.window_frame = {
    border_bottom_height = "0.1cell",
    border_top_height = "0.1cell",
    border_bottom_color = "#b7bdf8",
    border_top_color = "#b7bdf8",
  }

  -- Font configuration  
  config.font = wezterm.font('JetBrains Mono')
  config.font_size = 13.0

  -- Hyperlinks - from: https://akos.ma/blog/adopting-wezterm/
  config.hyperlink_rules = {
    { regex = "\\((\\w+://\\S+)\\)", format = "$1", highlight = 1 },
    { regex = "\\[(\\w+://\\S+)\\]", format = "$1", highlight = 1 },
    { regex = "\\{(\\w+://\\S+)\\}", format = "$1", highlight = 1 },
    { regex = "<(\\w+://\\S+)>",     format = "$1", highlight = 1 },
    { regex = "[^(]\\b(\\w+://\\S+[)/a-zA-Z0-9-]+)", format = "$1", highlight = 1 },
  }

  -- Window decorations - removes title bar but keeps resize capability
  config.window_decorations = 'RESIZE' 
  config.window_close_confirmation = "NeverPrompt"
  
  -- Window padding
  config.window_padding = {
    left = 3,
    right = 3,
    top = 0,
    bottom = 3,
  }

  -- Tab bar settings - minimal but shows workspace name
  config.enable_tab_bar = true
  config.use_fancy_tab_bar = false  -- Use retro tab bar (more minimal)
  config.hide_tab_bar_if_only_one_tab = false  -- Always show to display workspace
  config.tab_bar_at_bottom = true  -- Tab bar at bottom

  -- Scrollback
  config.scrollback_lines = 10000

  -- Reload config automatically
  config.automatically_reload_config = true
end

return M