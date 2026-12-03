vim.api.nvim_set_keymap('t', '<Esc><Esc>', [[<C-\><C-n>]], { noremap = true, silent = true })

vim.api.nvim_create_autocmd("TermOpen", {
  pattern = "*",
  callback = function(ev)
    if vim.api.nvim_get_current_buf() == ev.buf then
      vim.cmd("startinsert")
    end
  end,
})

local term_context = {
  buf = -1,
  win = -1,
}

local function is_live_terminal(buf)
  if not vim.api.nvim_buf_is_valid(buf) then
    return false
  end
  if vim.bo[buf].buftype ~= 'terminal' then
    return false
  end
  local job_id = vim.b[buf].terminal_job_id
  return job_id ~= nil and vim.fn.jobwait({ job_id }, 0)[1] == -1
end

local create_terminal = function(input_buf)
  local buf
  if is_live_terminal(input_buf) then
    buf = input_buf
  else
    buf = vim.api.nvim_create_buf(false, true)
  end

  local width = math.min(50, math.max(10, vim.o.columns - 4))
  local height = math.min(16, math.max(5, vim.o.lines - vim.o.cmdheight - 4))
  local opts = {
    relative = 'editor',
    width = width,
    height = height,
    col = math.max(0, vim.o.columns - width - 2),
    row = math.max(0, vim.o.lines - vim.o.cmdheight - height - 2),
    style = 'minimal',
    border = 'rounded',
  }
  local win = vim.api.nvim_open_win(buf, true, opts)

  vim.api.nvim_create_autocmd('WinClosed', {
    pattern = tostring(win),
    callback = function()
      if term_context.win == win then
        term_context.win = -1
      end
    end,
    once = true,
  })

  return { win, buf }
end

local toggle_term = function()
  if not vim.api.nvim_win_is_valid(term_context.win) then
    local term = create_terminal(term_context.buf)
    term_context.win = term[1]
    term_context.buf = term[2]
    if vim.bo[term_context.buf].buftype ~= 'terminal' then
      vim.cmd.terminal()
    end
    vim.cmd('startinsert')
  else
    vim.api.nvim_win_hide(term_context.win)
  end
end

vim.api.nvim_create_user_command('ToggleTerm', toggle_term, {})
-- vim.api.nvim_set_keymap('n', '<F6>', ':ToggleTerm<CR>', {
--   silent = true,
--   noremap = true
-- })
