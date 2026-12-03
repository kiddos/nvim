if vim.g.loaded_tmux_navigator then
  return
end
vim.g.loaded_tmux_navigator = 1

local opts = {
  no_mappings = false,
  disable_netrw_workaround = false,
  save_on_switch = 0, -- 0: off, 1: current buffer (:update), 2: all buffers (:wall)
  disable_when_zoomed = false,
  preserve_zoom = false,
  no_wrap = false,
}

local directions = {
  Left = 'h',
  Down = 'j',
  Up = 'k',
  Right = 'l',
  Previous = 'p',
}

local key_for_command = {
  Left = '<C-h>',
  Down = '<C-j>',
  Up = '<C-k>',
  Right = '<C-l>',
  Previous = '<C-\\>',
}

local function vim_navigate(direction)
  local ok = pcall(vim.cmd.wincmd, direction)
  if not ok then
    vim.api.nvim_echo({
      { 'E11: Invalid in command-line window; <CR> executes, CTRL-C quits: wincmd ' .. direction, 'ErrorMsg' },
    }, false, {})
  end
end

local tmux_env = vim.env.TMUX

if not opts.no_mappings then
  for name, lhs in pairs(key_for_command) do
    vim.keymap.set('n', lhs, '<Cmd>TmuxNavigate' .. name .. '<CR>', { silent = true })
  end

  if tmux_env and tmux_env ~= '' then
    for name, lhs in pairs(key_for_command) do
      if name ~= 'Previous' then
        local term_lhs = vim.api.nvim_replace_termcodes(lhs, true, false, true)
        local term_rhs = vim.api.nvim_replace_termcodes(
          '<C-\\><C-n><Cmd>TmuxNavigate' .. name .. '<CR>',
          true,
          false,
          true
        )
        vim.keymap.set('t', lhs, function()
          if vim.bo.filetype == 'fzf' then
            return term_lhs
          end
          return term_rhs
        end, { expr = true, silent = true })
      end
    end
  end

  if not opts.disable_netrw_workaround then
    if vim.g.Netrw_UserMaps == nil then
      vim.g.Netrw_UserMaps = { { '<C-l>', '<C-U>TmuxNavigateRight<cr>' } }
    else
      vim.api.nvim_echo({
        {
          'vim-tmux-navigator conflicts with netrw <C-l> mapping. See https://github.com/christoomey/vim-tmux-navigator#netrw or set `disable_netrw_workaround = true` to suppress this warning.',
          'ErrorMsg',
        },
      }, false, {})
    end
  end
end

if not tmux_env or tmux_env == '' then
  for name, dir in pairs(directions) do
    vim.api.nvim_create_user_command('TmuxNavigate' .. name, function()
      vim_navigate(dir)
    end, {})
  end
  return
end

local pane_position_from_direction = {
  h = 'left',
  j = 'bottom',
  k = 'top',
  l = 'right',
}

local tmux_flag_from_direction = {
  p = 'l',
  h = 'L',
  j = 'D',
  k = 'U',
  l = 'R',
}

local function tmux_or_tmate_executable()
  return tmux_env:find('tmate', 1, true) and 'tmate' or 'tmux'
end

local function tmux_socket()
  return vim.split(tmux_env, ',', { plain = true })[1]
end

local function tmux_command(args)
  local cmd = { tmux_or_tmate_executable(), '-S', tmux_socket() }
  vim.list_extend(cmd, args)
  local res = vim.system(cmd, { text = true }):wait()
  return res.stdout or ''
end

local function tmux_vim_pane_is_zoomed()
  return tonumber(vim.trim(tmux_command({ 'display-message', '-p', '#{window_zoomed_flag}' }))) == 1
end

vim.api.nvim_create_user_command('TmuxNavigatorProcessList', function()
  print(tmux_command({ 'run-shell', "ps -o state= -o comm= -t '#{pane_tty}'" }))
end, {})

local tmux_is_last_pane = false
local augroup = vim.api.nvim_create_augroup('tmux_navigator', { clear = true })
vim.api.nvim_create_autocmd('WinEnter', {
  group = augroup,
  callback = function()
    tmux_is_last_pane = false
  end,
})

local function should_forward_navigation_back_to_tmux(tmux_last_pane, at_tab_page_edge)
  if opts.disable_when_zoomed and tmux_vim_pane_is_zoomed() then
    return false
  end
  return tmux_last_pane or at_tab_page_edge
end

local function tmux_aware_navigate(direction)
  local nr = vim.fn.winnr()
  local tmux_last_pane = (direction == 'p' and tmux_is_last_pane)
  if not tmux_last_pane then
    vim_navigate(direction)
  end
  local at_tab_page_edge = (nr == vim.fn.winnr())

  -- Forward the switch panes command to tmux if:
  -- a) we're toggling between the last tmux pane;
  -- b) we tried switching windows in vim but it didn't have effect.
  if should_forward_navigation_back_to_tmux(tmux_last_pane, at_tab_page_edge) then
    if opts.save_on_switch == 1 then
      pcall(vim.cmd.update)
    elseif opts.save_on_switch == 2 then
      pcall(vim.cmd.wall)
    end

    local select_args = { 'select-pane', '-t', vim.env.TMUX_PANE or '', '-' .. tmux_flag_from_direction[direction] }
    if opts.preserve_zoom then
      table.insert(select_args, '-Z')
    end
    if opts.no_wrap and direction ~= 'p' then
      local select_cmd = table.concat(select_args, ' ')
      tmux_command({ 'if', '-F', string.format('#{pane_at_%s}', pane_position_from_direction[direction]), '', select_cmd })
    else
      tmux_command(select_args)
    end
    tmux_is_last_pane = true
  else
    tmux_is_last_pane = false
  end
end

for name, dir in pairs(directions) do
  vim.api.nvim_create_user_command('TmuxNavigate' .. name, function()
    tmux_aware_navigate(dir)
  end, {})
end
