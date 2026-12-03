if vim.g.loaded_commentary then
  return
end
vim.g.loaded_commentary = 1

local api = vim.api

local function surroundings()
  local fmt = vim.b.commentary_format
  if not fmt then
    fmt = vim.bo.commentstring
    if fmt == '' then
      fmt = '%s'
    else
      fmt = fmt:gsub('(%S)%%s', '%1 %%s'):gsub('%%s(%S)', '%%s %1')
    end
  end
  local parts = vim.split(fmt, '%s', { plain = true })
  return parts[1] or '', parts[2] or ''
end

local function strip_white_space(l, r, line)
  if l:sub(-1) == ' ' and not (line .. ' '):find(l, 1, true) and vim.startswith(line, l:sub(1, -2)) then
    l = l:sub(1, -2)
  end
  if r:sub(1, 1) == ' ' and (' ' .. line):sub(-(#r + 1)) ~= r and line:sub(-#r) == r:sub(2) then
    r = r:sub(2)
  end
  return l, r
end

local function split_non_ws_span(line)
  local first = line:find('%S')
  if not first then
    return nil
  end
  local last = line:find('%s*$') - 1
  return line:sub(1, first - 1), line:sub(first, last), line:sub(last + 1)
end

local function escape_block_digits(line, l, r, uncomment)
  local pat_l = vim.fn.substitute(l, [[\ze\S\s*$]], [[\\zs\\d\\*\\ze]], '')
  local pat_r = vim.fn.substitute(r, [[\S\zs]], [[\\zs\\d\\*\\ze]], '')
  local pattern = [[\M]] .. pat_l .. [[\|]] .. pat_r
  local repl = ([[\=substitute(submatch(0)+1-%d,"^0$\\|^-\\d*$","","")]]):format(uncomment)
  return vim.fn.substitute(line, pattern, repl, 'g')
end

local function go(lnum1, lnum2, force_uncomment)
  local l, r = surroundings()
  local uncomment = 2
  local buf_lines = api.nvim_buf_get_lines(0, lnum1 - 1, lnum2, false)

  for _, raw in ipairs(buf_lines) do
    local _, trimmed = split_non_ws_span(raw)
    trimmed = trimmed or ''
    local ll, rr = strip_white_space(l, r, trimmed)
    if #trimmed > 0 and (not vim.startswith(trimmed, ll) or #trimmed < #ll + #rr or (#rr > 0 and trimmed:sub(-#rr) ~= rr)) then
      uncomment = 0
      break
    end
  end

  local first_line = buf_lines[1] or ''
  local base_indent = vim.b.commentary_startofline and '' or (first_line:match('^%s*') or '')

  local new_lines = {}
  for _, line in ipairs(buf_lines) do
    if #r > 2 and not (l .. r):find('\\', 1, true) then
      line = escape_block_digits(line, l, r, uncomment)
    end

    local lead, trimmed, trail = split_non_ws_span(line)
    if force_uncomment or uncomment ~= 0 then
      if trimmed then
        local ll, rr = strip_white_space(l, r, trimmed)
        if vim.startswith(trimmed, ll) and #trimmed >= #ll + #rr and (#rr == 0 or trimmed:sub(-#rr) == rr) then
          line = lead .. trimmed:sub(#ll + 1, #trimmed - #rr) .. trail
        end
      end
    else
      if trimmed then
        local pre
        if vim.b.commentary_startofline then
          pre = ''
        else
          pre = vim.startswith(line, base_indent) and base_indent or lead
        end
        local body = line:sub(#pre + 1, #lead + #trimmed)
        line = pre .. l .. body .. r .. trail
      end
    end
    table.insert(new_lines, line)
  end

  api.nvim_buf_set_lines(0, lnum1 - 1, lnum2, false, new_lines)

  local modelines = vim.o.modelines
  local ok, err = pcall(function()
    vim.o.modelines = 0
    api.nvim_exec_autocmds('User', { pattern = 'CommentaryPost', modeline = false })
  end)
  vim.o.modelines = modelines
  if not ok then
    error(err)
  end
end

api.nvim_create_autocmd('FileType', {
  pattern = { 'webmacro', 'jsp' },
  callback = function(ev)
    local ft = vim.bo[ev.buf].filetype
    if ft == 'webmacro' then
      vim.bo[ev.buf].commentstring = '## %s'
    elseif ft == 'jsp' then
      vim.bo[ev.buf].commentstring = '<%-- %s --%>'
    end
  end,
})

api.nvim_create_user_command('Commentary', function(opts)
  go(opts.line1, opts.line2, opts.bang)
end, { range = true, bang = true })

local function map_comment(lhs, force_uncomment, desc)
  vim.keymap.set('n', lhs, function()
    local l1 = api.nvim_win_get_cursor(0)[1]
    local l2 = math.min(l1 + vim.v.count1 - 1, api.nvim_buf_line_count(0))
    go(l1, l2, force_uncomment)
  end, { silent = true, desc = desc })

  vim.keymap.set('x', lhs, function()
    local l1 = vim.fn.line('v')
    local l2 = vim.fn.line('.')
    if l1 > l2 then
      l1, l2 = l2, l1
    end
    api.nvim_feedkeys(api.nvim_replace_termcodes('<Esc>', true, false, true), 'nx', false)
    go(l1, l2, force_uncomment)
  end, { silent = true, desc = desc })
end

map_comment('<leader>cc', false, 'Toggle comment')
map_comment('<leader>cu', true, 'Uncomment lines')
