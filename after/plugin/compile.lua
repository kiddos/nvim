local api = vim.api

local register_command = function(filetype, keys, command)
  api.nvim_create_autocmd('FileType', {
    pattern = filetype,
    callback = function(ev)
      local run_compile = function()
        vim.cmd.update()
        api.nvim_command(command)
      end

      api.nvim_buf_create_user_command(ev.buf, 'Compile', run_compile, {
        force = true,
        desc = 'compile code',
      })

      for _, key in ipairs(keys) do
        vim.keymap.set({ 'n', 'i' }, key, run_compile, {
          buffer = ev.buf,
          silent = true,
          desc = 'compile code',
        })
      end
    end,
  })
end

local keys = { '<F33>', '<C-F9>' }

register_command({ 'c', 'cpp' }, keys, '!clang++ %:S -Wall -Wextra -Wshadow -std=c++20 -fsanitize=address -O1 -g -o %:r:S')
register_command({ 'rust' }, keys, '!rustc %:S')
register_command({ 'cuda' }, keys, '!nvcc %:S -o %:r:S')
register_command({ 'java' }, keys, '!javac %:S')
register_command({ 'kotlin' }, keys, '!kotlinc %:S -include-runtime -d %:r:S.jar')
