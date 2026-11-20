local function set_cpfinder_diagnostics(enabled)
  local clients = vim.lsp.get_clients({ name = 'cpfinderls' })
  if #clients == 0 then
    vim.notify('cpfinderls is not attached', vim.log.levels.WARN)
    return
  end

  local method = enabled and 'cpfinder/enableDiagnostics' or 'cpfinder/disableDiagnostics'
  for _, client in ipairs(clients) do
    client:request(method, vim.NIL, function(err)
      if err then
        vim.notify(
          string.format('cpfinderls %s failed: %s', method, err.message or vim.inspect(err)),
          vim.log.levels.ERROR
        )
        return
      end
      if enabled then
        vim.notify('cpfinder diagnostics enabled', vim.log.levels.INFO)
      else
        vim.notify('cpfinder diagnostics disabled', vim.log.levels.INFO)
      end
    end)
  end
end

vim.api.nvim_create_user_command('CpfinderDiagnosticsStart', function()
  set_cpfinder_diagnostics(true)
end, { desc = 'Enable cpfinder LSP diagnostics' })

vim.api.nvim_create_user_command('CpfinderDiagnosticsStop', function()
  set_cpfinder_diagnostics(false)
end, { desc = 'Disable cpfinder LSP diagnostics' })

return {
  cmd = { 'cpfinder', '--lsp' },
  root_markers = { '.git' },
}
