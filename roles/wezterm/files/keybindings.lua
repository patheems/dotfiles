local wezterm = require 'wezterm'
local act = wezterm.action
local workspaces_module = require 'workspaces'

local M = {}

-- Leader key (optional - commented out by default to use macOS defaults)
-- Uncomment if you want tmux-style leader key
-- M.leader = { key = 'a', mods = 'CTRL', timeout_milliseconds = 1000 }

-- Custom keybindings
-- These complement macOS defaults rather than replace them
M.keys = {
  -- ============================================
  -- WORKSPACE MANAGEMENT
  -- ============================================
  -- Right-hand friendly workspace switching
  -- Using right-side number keys for quick workspace access
  {
    key = '9',
    mods = 'ALT',
    action = act.ShowLauncherArgs {
      flags = 'FUZZY|WORKSPACES',
    },
  },
  -- ALT+a, then ALT+w: fuzzy-pick a project and open it in herdr in the
  -- 'agents' workspace (see M.key_tables.workspace below).
  {
    key = 'a',
    mods = 'ALT',
    action = act.ActivateKeyTable {
      name = 'workspace',
      one_shot = true,
      timeout_milliseconds = 1000,
    },
  },
}

-- Dynamically add workspace keybindings from workspaces definition
for i, ws in ipairs(workspaces_module.workspaces) do
  if i <= 9 then  -- Only bind keys 1-9
    table.insert(M.keys, {
      key = tostring(i),
      mods = 'ALT',
      action = act.SwitchToWorkspace {
        name = ws.name,
        spawn = {
          cwd = ws.path,
        },
      },
    })
  end
end

-- Continue with rest of keybindings
local additional_keys = {
  -- Cycle through workspaces (right-hand friendly with bracket keys)
  {
    key = ']',
    mods = 'CMD',
    action = act.SwitchWorkspaceRelative(1),
  },
  {
    key = '[',
    mods = 'CMD',
    action = act.SwitchWorkspaceRelative(-1),
  },

  -- ============================================

  -- ============================================
  -- PANE MANAGEMENT (Right-hand optimized)
  -- ============================================
  -- Arrow keys with CMD for pane navigation (right hand stays on arrow keys)
  {
    key = 'LeftArrow',
    mods = 'CMD',
    action = act.ActivatePaneDirection 'Left',
  },
  {
    key = 'RightArrow',
    mods = 'CMD',
    action = act.ActivatePaneDirection 'Right',
  },
  {
    key = 'UpArrow',
    mods = 'CMD',
    action = act.ActivatePaneDirection 'Up',
  },
  {
    key = 'DownArrow',
    mods = 'CMD',
    action = act.ActivatePaneDirection 'Down',
  },

  -- Pane resizing with CMD+SHIFT+Arrows (right hand stays on arrows)
  {
    key = 'LeftArrow',
    mods = 'CMD|SHIFT',
    action = act.AdjustPaneSize { 'Left', 5 },
  },
  {
    key = 'RightArrow',
    mods = 'CMD|SHIFT',
    action = act.AdjustPaneSize { 'Right', 5 },
  },
  {
    key = 'UpArrow',
    mods = 'CMD|SHIFT',
    action = act.AdjustPaneSize { 'Up', 5 },
  },
  {
    key = 'DownArrow',
    mods = 'CMD|SHIFT',
    action = act.AdjustPaneSize { 'Down', 5 },
  },

  -- ============================================
  -- SPLIT PANES (Right-hand on Enter/Backslash)
  -- ============================================
  -- Split horizontal with CMD+\ (right pinky on backslash)
  {
    key = '\\',
    mods = 'CMD',
    action = act.SplitHorizontal { domain = 'CurrentPaneDomain' },
  },
  -- Split vertical with CMD+- (right hand on minus key)
  {
    key = '-',
    mods = 'CMD',
    action = act.SplitVertical { domain = 'CurrentPaneDomain' },
  },
  -- Close pane with CMD+W (standard macOS, right hand)
  {
    key = 'w',
    mods = 'CMD',
    action = act.CloseCurrentPane { confirm = true },
  },

  -- ============================================
  -- FONT SIZE (Right-hand on =/- keys)
  -- ============================================
  {
    key = '=',
    mods = 'CMD',
    action = act.IncreaseFontSize,
  },
  {
    key = '-',
    mods = 'CMD|SHIFT',
    action = act.DecreaseFontSize,
  },
  {
    key = '0',
    mods = 'CMD',
    action = act.ResetFontSize,
  },
}

-- Merge additional keys into main keys table
for _, key in ipairs(additional_keys) do
  table.insert(M.keys, key)
end

-- Key tables (for modal keybindings if needed)
M.key_tables = {
  workspace = {
    -- Fuzzy-pick a project from ~/Projects/{Clients,Personal,Work} and open
    -- it as a herdr workspace inside the 'agents' WezTerm workspace
    -- (_proj_open in roles/zsh/files/zsh/workspace_functions.zsh).
    {
      key = 'w',
      mods = 'ALT',
      action = wezterm.action_callback(function(window, pane)
        local base = wezterm.home_dir .. '/Projects'
        local choices = {}

        -- List each folder directly under a category (e.g. Clients/acme), plus
        -- any git repo below it, up to max_depth deep (e.g. Clients/acme/repo).
        -- Plain folders below the top level (_backup, docs, ...) are searched
        -- for repos but not listed. read_dir fails on files, which skips them.
        local max_depth = 3
        local function collect(dir, label, depth)
          local ok, entries = pcall(wezterm.read_dir, dir)
          if not ok then
            return
          end
          table.sort(entries)
          for _, path in ipairs(entries) do
            local name = path:match('[^/]+$')
            local ok_sub, sub = pcall(wezterm.read_dir, path)
            if ok_sub and name:sub(1, 1) ~= '.' then
              local sub_label = label .. '/' .. name
              local is_repo = false
              for _, child in ipairs(sub) do
                if child:match('[^/]+$') == '.git' then
                  is_repo = true
                  break
                end
              end
              if depth == 1 or is_repo then
                table.insert(choices, { id = path, label = sub_label })
              end
              if not is_repo and depth < max_depth then
                collect(path, sub_label, depth + 1)
              end
            end
          end
        end

        for _, cat in ipairs { 'Clients', 'Personal', 'Work' } do
          collect(base .. '/' .. cat, cat, 1)
        end

        window:perform_action(
          act.InputSelector {
            title = 'Project workspace',
            fuzzy = true,
            choices = choices,
            action = wezterm.action_callback(function(win, p, id, label)
              if not id then
                return
              end
              -- Show herdr (started by the agents workspace on first visit),
              -- then let _proj_open focus/create the project's herdr workspace.
              -- It only uses herdr's socket API, so no terminal is needed.
              win:perform_action(act.SwitchToWorkspace { name = 'agents' }, p)
              wezterm.background_child_process {
                '/bin/zsh', '-c',
                'source "$HOME/.config/zsh/workspace_functions.zsh" && _proj_open "$1"',
                'proj', id,
              }
            end),
          },
          pane
        )
      end),
    },
    { key = 'Escape', action = 'PopKeyTable' },
  },
}

return M