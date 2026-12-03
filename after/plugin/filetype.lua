vim.filetype.add({
  extension = {
    i = 'swig',
    swg = 'swig',
    BUILD = 'bzl',
    m = 'objc',
    mm = 'objcpp',
    h = 'cpp',
    pro = 'make',
    wmm = 'webmacro',
    snippets = 'snippets',
    ['clang-format'] = 'clangformat',
    yapf = 'yapf',
  },
  filename = {
    ['.clang-format'] = 'clangformat',
    ['.yapf'] = 'yapf',
  },
})
