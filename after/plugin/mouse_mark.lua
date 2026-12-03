local api = vim.api

local namespace = api.nvim_create_namespace("right_click_mark")

api.nvim_create_user_command('RightClickSetMark', function()
  local pos = api.nvim_win_get_cursor(0)
  local bufnr = api.nvim_get_current_buf()
  api.nvim_buf_set_extmark(bufnr, namespace, pos[1] - 1, 0, {
    sign_text = "▶",
    sign_hl_group = "WarningMsg",
  })
end, {})

api.nvim_create_user_command('RightClickCancelAllMarks', function()
  local bufnr = api.nvim_get_current_buf()
  api.nvim_buf_clear_namespace(bufnr, namespace, 0, -1)
end, {})

local function register_mark_menu(command, menu)
  api.nvim_command('nnoremenu Mark.' .. menu:gsub(' ', '\\ ') .. ' :' .. command .. '<CR>')
end

register_mark_menu('RightClickSetMark', 'Set Mark 🦘')
register_mark_menu('RightClickCancelAllMarks', 'Clear Marks 🧸')

local function show_menu()
  local mouse = vim.fn.getmousepos()
  if mouse.winid ~= 0 and api.nvim_win_is_valid(mouse.winid) and mouse.line > 0 then
    api.nvim_set_current_win(mouse.winid)
    local buf = api.nvim_win_get_buf(mouse.winid)
    local max_line = api.nvim_buf_line_count(buf)
    local row = math.min(mouse.line, max_line)
    local col = math.max(0, mouse.column - 1)
    api.nvim_win_set_cursor(mouse.winid, { row, col })
  end

  if vim.fn.pumvisible() == 0 then
    api.nvim_command('popup Mark')
  end
end

vim.keymap.set('n', '<RightMouse>', show_menu, { silent = true })
