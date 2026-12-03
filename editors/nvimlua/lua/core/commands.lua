vim.api.nvim_create_user_command('CD', function()
  vim.cmd 'lcd %:p:h'
  vim.cmd('Neotree dir=' .. vim.fn.expand '%:p:h')
end, {})
vim.api.nvim_create_user_command('LSP', function(opts)
  local ok, mappings = pcall(require, 'mason-lspconfig.mappings')
  if not ok then
    print('mason-lspconfig not available')
    return
  end
  local result = mappings.get_mason_map().package_to_lspconfig[opts.args]
  print(result or ('No lspconfig mapping found for: ' .. opts.args))
end, { nargs = 1 })

-- Copy a path to the system clipboard (cross-platform; replaces `!bash cpdir`,
-- which relied on bash + pbcopy)
local function copy_path(path)
  vim.fn.setreg('+', path)
  print('"' .. path .. '" copied to clipboard')
end
vim.api.nvim_create_user_command('CPDIR', function()
  copy_path(vim.fn.getcwd())
end, {})
vim.api.nvim_create_user_command('CPD', function()
  vim.cmd 'lcd %:p:h'
  copy_path(vim.fn.getcwd())
end, {})
vim.api.nvim_create_user_command('CPF', function()
  vim.cmd 'lcd %:p:h'
  copy_path(vim.fn.expand '%:p')
end, {})

vim.api.nvim_create_autocmd('TextYankPost', {
  callback = function()
    vim.highlight.on_yank { timeout = 500 }
  end,
})
vim.api.nvim_create_autocmd("BufEnter", {
  pattern = "*",
  callback = function()
    if vim.bo.filetype == "neo-tree" then
      vim.schedule(function()
        vim.wo.relativenumber = true
        vim.wo.number = true
      end)
    end
  end,
})
