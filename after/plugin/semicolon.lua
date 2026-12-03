vim.api.nvim_create_autocmd('FileType', {
  pattern = {
    'c',
    'cpp',
    'cuda',
    'arduino',
    'java',
    'jsp',
    'javascript',
    'typescript',
    'javascriptreact',
    'typescriptreact',
    'css',
    'dart',
    'rust',

    'matlab',
    'php',
    'objc',
    'objcpp',
  },
  callback = function(ev)
    vim.keymap.set('n', ';', '$a;', { buffer = ev.buf })
  end,
})
