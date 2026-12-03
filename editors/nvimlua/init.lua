require 'core.options' -- Load general options
require 'core.keymaps' -- Load general keymaps
require 'core.commands'
-- require 'core.filetypes'
-- require 'core.diagnostics'

-- select snippets with Ctrl Y

-- Set up the Lazy plugin manager
local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = 'https://github.com/folke/lazy.nvim.git'
  local out = vim.fn.system {
    'git',
    'clone',
    '--filter=blob:none',
    '--branch=stable',
    lazyrepo,
    lazypath,
  }
  if vim.v.shell_error ~= 0 then
    error('Error cloning lazy.nvim:\n' .. out)
  end
end
vim.opt.rtp:prepend(lazypath)

-- Set up plugins
require('lazy').setup({
--  require 'plugins.neotree',
--  require 'plugins.colortheme',
--  -- require 'plugins.bufferline',
--  require 'plugins.lualine',
--  require 'plugins.treesitter',
--  require 'plugins.treesitter-textobjects',
--  require 'plugins.telescope',
--  require 'plugins.lsp',
--  require 'plugins.conform',
--  require 'plugins.autocompletion',
--  require 'plugins.none-ls',
--  require 'plugins.gitsigns',
--  require 'plugins.alpha',
--  require 'plugins.indent-blankline',
--  require 'plugins.comment',
--  require 'plugins.metals',
--  require 'plugins.dap',
--  -- require 'plugins.vimspector',
--  require 'plugins.misc',
}, {
  install = { missing = true },
})

-- The line beneath this is called `modeline`. See `:help modeline`
-- vim: ts=2 sts=2 sw=2 et
