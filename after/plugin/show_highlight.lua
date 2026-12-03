vim.api.nvim_create_user_command('ShowHighlight', function()
  vim.show_pos()
end, { desc = 'Show highlight and syntax groups at cursor' })
