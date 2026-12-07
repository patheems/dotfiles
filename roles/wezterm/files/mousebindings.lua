-- Mouse bindings configuration
local wezterm = require 'wezterm'
local act = wezterm.action
local M = {}

function M.apply_to_config(config)
  config.mouse_bindings = {
    -- Right-click to copy selection to clipboard
    {
      event = { Down = { streak = 1, button = "Right" } },
      mods = "NONE",
      action = act.CopyTo("Clipboard"),
    },
    
    -- Middle-click to split pane horizontally
    {
      event = { Down = { streak = 1, button = "Middle" } },
      mods = "NONE",
      action = act.SplitHorizontal { domain = "CurrentPaneDomain" },
    },
    
    -- Shift+Middle-click to close current pane (without confirmation)
    {
      event = { Down = { streak = 1, button = "Middle" } },
      mods = "SHIFT",
      action = act.CloseCurrentPane { confirm = false },
    },
  }
end

return M