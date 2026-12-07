-- Main WezTerm configuration file
local wezterm = require 'wezterm'
local config = wezterm.config_builder()

-- Import modules. workspaces.init() must run here, before 'keybindings' is
-- required - it does an async directory check that can't run inside require.
local workspaces = require 'workspaces'
workspaces.init()
local appearance = require 'appearance'
local keybindings = require 'keybindings'
local mouse = require 'mousebindings'

-- Apply appearance settings
appearance.apply_to_config(config)

-- Apply keybindings
config.keys = keybindings.keys
config.key_tables = keybindings.key_tables
config.leader = keybindings.leader

-- Apply mouse bindings
mouse.apply_to_config(config)

-- Set up workspaces on startup
wezterm.on('gui-startup', workspaces.setup)

-- Set up panes for non-default workspace when first switching to it
wezterm.on('update-status', function(window, pane)
  local workspace_name = window:active_workspace()
  local ws = workspaces.get_workspace_by_name(workspace_name)
  
  if not ws then return end
  
  -- Track which workspaces have had panes created
  if not wezterm.GLOBAL.workspace_panes_created then
    wezterm.GLOBAL.workspace_panes_created = {}
  end
  
  -- Create panes for workspace if not already created
  if not wezterm.GLOBAL.workspace_panes_created[workspace_name] and not ws.default then
    wezterm.GLOBAL.workspace_panes_created[workspace_name] = true
    
    local tab = window:mux_window():active_tab()
    local main_pane = tab:active_pane()

    -- Agents workspace: launch herdr directly, skip the dev layout
    if ws.agent then
      main_pane:send_text('herdr\n')
      return
    end

    -- Worktrunk workspace: launch wt directly, skip the dev layout
    if ws.worktrunk then
      main_pane:send_text('wt\n')
      return
    end

    -- Split horizontally to create top and bottom rows
    local bottom_left_pane = main_pane:split {
      direction = 'Bottom',
      size = 0.5,
      cwd = ws.path,
    }
    
    -- Split top pane to create LAZYGIT
    local lazygit_pane = main_pane:split {
      direction = 'Right',
      size = 0.5,
      cwd = ws.path,
    }
    lazygit_pane:send_text('lazygit\n')
    
    -- Split bottom pane 70/30 with btop on the right
    local btop_pane = bottom_left_pane:split {
      direction = 'Right',
      size = 0.3,
      cwd = ws.path,
    }
    btop_pane:send_text('btop\n')
  end
end)

-- Display current workspace in the right status area
-- Using Catppuccin Macchiato colors
wezterm.on('update-right-status', function(window, pane)
  local workspace = window:active_workspace()
  
  -- Catppuccin Macchiato colors
  local colors = {
    bg = '#1e2030',      -- Mantle
    fg = '#cad3f5',      -- Text
    accent = '#8aadf4',  -- Blue
  }
  
  window:set_right_status(wezterm.format {
    { Background = { Color = colors.bg } },
    { Foreground = { Color = colors.accent } },
    { Attribute = { Intensity = 'Bold' } },
    { Text = '  ' .. workspace .. '  ' },
  })
end)

return config