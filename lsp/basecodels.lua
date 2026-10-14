local uv = vim.uv or vim.loop

local current_dir = uv.cwd()

return {
  cmd = {
    'basecode-lsp',
    '--root-folder=' .. current_dir,
  },
  on_attach = function(client, _)
    local home = uv.os_homedir()
    local snippet_dir = home .. '/.config/nvim/snippets'
    client:notify('basecode/setSnippetFolders', {
      snippet_dir
    })
  end,
}
