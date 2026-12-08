-- Flat, single-file version of editors/nvimlua.
-- Everything that configures or depends on a plugin is commented out for now.
--
--  In general for Neovim Lua config, the reference docs are:
--  - :h events — all autocmd events
--  - :h vim.o — all options
--  - :h vim.keymap.set — keymap API
--  - :h lua-guide — overview of the whole Lua API

-- =============================================================================
-- Colors (was lua/core/colors.lua)
-- =============================================================================
local colors = {
  white      = '#ffffff',
  offwhite   = '#e0e2e4',
  black      = '#000000',
  offblack   = '#111111',
  red        = '#ff5370',
  redred     = '#ff0000',
  darkred    = '#380015',
  orange     = '#e97600',
  yellow     = '#ffcd22',
  green      = '#93c763',
  cyan       = '#89ddff',
  blue       = '#678cb1',
  paleblue   = '#b2ccd6',
  purple     = '#a082bd',
  darkpurple = '#2b0342',
  pink       = '#f5bcf1',
  brightpink = '#de1fcf',
  brown      = '#c17e70',
  lightgray  = '#808080',
  midgray    = '#606060',
  darkgray   = '#404040',
  tan        = '#d2a679',
  beige      = '#ead2a8',
  floatbg    = '#161616',
  indentline = '#333333',
}

-- =============================================================================
-- Options (was lua/core/options.lua)
-- =============================================================================
vim.wo.number = true -- Make line numbers default (default: false)
vim.o.relativenumber = true -- Set relative numbered lines (default: false)
vim.o.clipboard = 'unnamedplus' -- Sync clipboard between OS and Neovim. (default: '')
vim.o.wrap = false -- Display lines as one long line (default: true)
vim.o.linebreak = true -- Companion to wrap, don't split words (default: false)
vim.o.mouse = '' -- Disable mouse (default: '')
vim.o.autoindent = true -- Copy indent from current line when starting new one (default: true)
vim.o.ignorecase = false -- Case-insensitive searching UNLESS \C or capital in search (default: false)
vim.o.smartcase = true -- Smart case (default: false)
vim.o.shiftwidth = 2 -- The number of spaces inserted for each indentation (default: 8)
vim.o.tabstop = 2 -- Insert n spaces for a tab (default: 8)
vim.o.softtabstop = 2 -- Number of spaces that a tab counts for while performing editing operations (default: 0)
vim.o.expandtab = true -- Convert tabs to spaces (default: false)
vim.o.scrolloff = 4 -- Minimal number of screen lines to keep above and below the cursor (default: 0)
vim.o.sidescrolloff = 8 -- Minimal number of screen columns either side of cursor if wrap is `false` (default: 0)
vim.o.cursorline = false -- Highlight the current line (default: false)
vim.o.splitbelow = true -- Force all horizontal splits to go below current window (default: false)
vim.o.splitright = true -- Force all vertical splits to go to the right of current window (default: false)
vim.o.hlsearch = false -- Set highlight on search (default: true)
vim.o.showmode = true --
vim.opt.termguicolors = true -- Set termguicolors to enable highlight groups (default: false)
vim.o.whichwrap = 'bs<>[]hl' -- Which "horizontal" keys are allowed to travel to prev/next line (default: 'b,s')
vim.o.numberwidth = 4 -- Set number column width to 2 {default 4} (default: 4)
vim.o.swapfile = false -- Creates a swapfile (default: true)
vim.o.smartindent = true -- Make indenting smarter again (default: false)
vim.o.showtabline = 0 -- Never show native tabline (using lualine buffers instead)
vim.o.backspace = 'indent,eol,start' -- Allow backspace on (default: 'indent,eol,start')
vim.o.pumheight = 10 -- Pop up menu height (default: 0)
vim.o.conceallevel = 0 -- So that `` is visible in markdown files (default: 1)
vim.wo.signcolumn = 'yes' -- Keep signcolumn on by default (default: 'auto')
vim.o.fileencoding = 'utf-8' -- The encoding written to a file (default: 'utf-8')
vim.o.cmdheight = 1 -- More space in the Neovim command line for displaying messages (default: 1)
vim.o.breakindent = true -- Enable break indent (default: false)
vim.o.updatetime = 250 -- Decrease update time (default: 4000)
vim.o.timeoutlen = 300 -- Time to wait for a mapped sequence to complete (in milliseconds) (default: 1000)
vim.o.backup = false -- Creates a backup file (default: false)
vim.o.writebackup = false -- If a file is being edited by another program (or was written to file while editing with another program), it is not allowed to be edited (default: true)
vim.o.undofile = true -- Save undo history (default: false)
vim.o.completeopt = 'menuone,noselect' -- Set completeopt to have a better completion experience (default: 'menu,preview')
vim.opt.shortmess:append 'c' -- Don't give |ins-completion-menu| messages (default: does not include 'c')
vim.opt.iskeyword:append '-' -- Hyphenated words recognized by searches (default: does not include '-')
vim.opt.formatoptions:remove { 'c', 'r', 'o' } -- Don't insert the current comment leader automatically for auto-wrapping comments using 'textwidth', hitting <Enter> in insert mode, or hitting 'o' or 'O' in normal mode. (default: 'croql')
vim.opt.runtimepath:remove '/usr/share/vim/vimfiles' -- Separate Vim plugins from Neovim in case Vim still in use (default: includes this path if Vim is installed)
vim.o.colorcolumn = '88'
vim.o.winborder = 'double'
-- vim.o.textwidth = 91
-- vim.o.columns = 95

-- Windows: use PowerShell 7 for :!, :terminal, system() instead of cmd.exe
-- (settings from `:help shell-powershell`)
if vim.fn.has 'win32' == 1 and vim.fn.executable 'pwsh' == 1 then
  vim.o.shell = 'pwsh'
  vim.o.shellcmdflag = '-NoLogo -NonInteractive -ExecutionPolicy RemoteSigned -Command '
    .. '[Console]::InputEncoding=[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new();'
    .. '$PSDefaultParameterValues[\'Out-File:Encoding\']=\'utf8\';'
    .. '$PSStyle.OutputRendering=\'plaintext\';'
    .. 'Remove-Alias -Force -ErrorAction SilentlyContinue tee;'
  vim.o.shellredir = '2>&1 | %%{ "$_" } | Out-File %s; exit $LastExitCode'
  vim.o.shellpipe = '2>&1 | %%{ "$_" } | tee %s; exit $LastExitCode'
  vim.o.shellquote = ''
  vim.o.shellxquote = ''
end

-- Python provider: use the python inside the pynvim uv tool env
-- (`uv tool install pynvim`), not the launcher in a "shims" folder, which
-- :checkhealth mistakes for a pyenv shim. Skipped if pynvim isn't installed.
do
  local is_win = vim.fn.has 'win32' == 1
  local tool_dir = vim.env.UV_TOOL_DIR
    or (is_win and vim.env.APPDATA .. '/uv/tools')
    or ((vim.env.XDG_DATA_HOME or vim.env.HOME .. '/.local/share') .. '/uv/tools')
  local python = tool_dir .. (is_win and '/pynvim/Scripts/python.exe' or '/pynvim/bin/python')
  if vim.fn.executable(python) == 1 then
    vim.g.python3_host_prog = python
  end
end

-- =============================================================================
-- Keymaps (was lua/core/keymaps.lua)
-- =============================================================================
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

vim.keymap.set({ 'n', 'v' }, '<Space>', '<Nop>', { silent = true })

local opts = { noremap = true, silent = true }

-- delete single character without copying into register
-- vim.keymap.set('n', 'x', '"_x', opts)

-- Buffer navigation
vim.keymap.set('n', '<Tab>', ':bnext<CR>', opts)
vim.keymap.set('n', '<S-Tab>', ':bprevious<CR>', opts)

-- Window navigation
vim.keymap.set('n', '<A-h>', '<C-w>h', opts)
vim.keymap.set('n', '<A-j>', '<C-w>j', opts)
vim.keymap.set('n', '<A-k>', '<C-w>k', opts)
vim.keymap.set('n', '<A-l>', '<C-w>l', opts)
vim.keymap.set('t', '<A-k>', '<C-\\><C-N><C-w>k', opts)
vim.keymap.set('t', '<A-l>', '<C-\\><C-N><C-w>l', opts)

-- Move lines up/down in visual mode
vim.keymap.set('v', '<M-j>', ":m '>+1<CR>gv=gv", opts)
vim.keymap.set('v', '<M-k>', ":m '<-2<CR>gv=gv", opts)

-- Resize windows
vim.keymap.set('n', '<A-Up>', ':resize -2<CR>', opts)
vim.keymap.set('n', '<A-Down>', ':resize +2<CR>', opts)
vim.keymap.set('n', '<A-Right>', ':vertical resize +2<CR>', opts)
vim.keymap.set('n', '<A-Left>', ':vertical resize -2<CR>', opts)

-- Close buffer without closing window
vim.keymap.set('n', '<M-w>', ':bp<cr>:bd #<cr>', opts)
-- Close window
vim.keymap.set('n', '<M-W>', ':close<cr>', opts)

-- Column widths
vim.keymap.set('n', '<leader>1', ':set columns=91<cr>', opts)
vim.keymap.set('n', '<leader>2', ':set columns=180<cr>', opts)

-- Yank cwd to clipboard
vim.keymap.set('n', '<M-y>', ':let @+=getcwd()<cr>', opts)

-- -- Show syntax stack under cursor
-- vim.keymap.set('n', '<leader>so', function()
--   local stack = vim.fn.synstack(vim.fn.line '.', vim.fn.col '.')
--   print(vim.inspect(vim.fn.map(stack, 'synIDattr(v:val, "name")')))
-- end, opts)
-- Show the highlight stack under the cursor (treesitter captures, syntax
-- groups, and LSP semantic tokens) — Same as running :Inspect.
vim.keymap.set('n', '<leader>so', vim.show_pos, { desc = 'Show highlight groups under cursor' })

-- [plugin: Comment.nvim] Comment toggle
-- vim.keymap.set('n', '<leader>/', function()
--   require('Comment.api').toggle.linewise.count(vim.v.count1)
-- end, opts)
-- vim.keymap.set('v', '<leader>/', '<Plug>(comment_toggle_linewise_visual)', opts)

-- [plugin: conform.nvim] Format using conform (stylua, ruff, prettier, shfmt, etc.)
-- Falls back to any available LSP formatter (e.g. metals for Scala)
-- vim.keymap.set('n', '<leader>F', function()
--   require('conform').format {
--     async = true,
--     lsp_format = 'fallback',
--   }
-- end, opts)

-- Diagnostics
vim.keymap.set('n', '[d', function()
  vim.diagnostic.jump { count = -1, float = true }
end, { desc = 'Prev diagnostic' })

vim.keymap.set('n', ']d', function()
  vim.diagnostic.jump { count = 1, float = true }
end, { desc = 'Next diagnostic' })

vim.keymap.set(
  'n',
  '<leader>l',
  vim.diagnostic.open_float,
  { desc = 'Open floating diagnostic' }
)

vim.keymap.set('n', '<leader>q', function()
  -- If a location list window is already open, close it; otherwise populate
  -- it with diagnostics and open it.
  local loclist = vim.fn.getloclist(0, { winid = 0 })
  if loclist.winid ~= 0 then
    vim.cmd.lclose()
  else
    vim.diagnostic.setloclist()
  end
end, { desc = 'Toggle diagnostics list' })

-- =============================================================================
-- Commands & autocmds (was lua/core/commands.lua)
-- =============================================================================
vim.api.nvim_create_user_command('CD', function()
  vim.cmd 'lcd %:p:h'
  -- [plugin: neo-tree]
  -- vim.cmd('Neotree dir=' .. vim.fn.expand '%:p:h')
end, {})

-- [plugin: mason-lspconfig] :LSP <mason package> -> lspconfig name
-- vim.api.nvim_create_user_command('LSP', function(opts)
--   local ok, mappings = pcall(require, 'mason-lspconfig.mappings')
--   if not ok then
--     print('mason-lspconfig not available')
--     return
--   end
--   local result = mappings.get_mason_map().package_to_lspconfig[opts.args]
--   print(result or ('No lspconfig mapping found for: ' .. opts.args))
-- end, { nargs = 1 })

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

-- [plugin: neo-tree] show line numbers in the neo-tree window
-- vim.api.nvim_create_autocmd("BufEnter", {
--   pattern = "*",
--   callback = function()
--     if vim.bo.filetype == "neo-tree" then
--       vim.schedule(function()
--         vim.wo.relativenumber = true
--         vim.wo.number = true
--       end)
--     end
--   end,
-- })

-- =============================================================================
-- Filetypes (was lua/core/filetypes.lua — not loaded in nvimlua either)
-- =============================================================================
-- vim.api.nvim_create_autocmd('BufReadPost', { pattern = '*.tfvars',        command = 'set filetype=terraform' })
-- vim.api.nvim_create_autocmd('BufReadPost', { pattern = 'terraform.tfstate', command = 'set filetype=json' })
-- vim.api.nvim_create_autocmd('BufReadPost', { pattern = 'justfile.local',  command = 'set filetype=just' })

-- =============================================================================
-- Diagnostics (was lua/core/diagnostics.lua — not loaded in nvimlua either)
-- =============================================================================
-- -- Prevent LSP from overwriting treesitter color settings
-- -- https://github.com/NvChad/NvChad/issues/1907
-- vim.hl.priorities.semantic_tokens = 95 -- Or any number lower than 100, treesitter's priority level
--
-- -- Appearance of diagnostics
-- vim.diagnostic.config {
--   virtual_text = {
--     prefix = '●',
--     -- Add a custom format function to show error codes
--     format = function(diagnostic)
--       local code = diagnostic.code and string.format('[%s]', diagnostic.code) or ''
--       return string.format('%s %s', code, diagnostic.message)
--     end,
--   },
--   underline = false,
--   update_in_insert = true,
--   float = {
--     source = true, -- Or "if_many"
--   },
--   signs = {
--     text = {
--       [vim.diagnostic.severity.ERROR] = ' ',
--       [vim.diagnostic.severity.WARN] = ' ',
--       [vim.diagnostic.severity.INFO] = ' ',
--       [vim.diagnostic.severity.HINT] = '󰌵 ',
--     },
--   },
--   -- Make diagnostic background transparent
--   on_ready = function()
--     vim.cmd 'highlight DiagnosticVirtualText guibg=NONE'
--   end,
-- }

-- =============================================================================
-- Colorscheme: meeahmi (was colors/meeahmi.lua, loaded via lazy as a local dir)
-- =============================================================================
do
  local c = colors

  vim.cmd 'highlight clear'
  if vim.fn.exists 'syntax_on' == 1 then vim.cmd 'syntax reset' end
  vim.g.colors_name = 'meeahmi'

  vim.g.terminal_color_background = c.black
  vim.g.terminal_color_foreground = c.offwhite

  local function hl(group, hl_opts)
    vim.api.nvim_set_hl(0, group, hl_opts)
  end

  -- General Editor
  hl('ColorColumn',   { bg = c.offblack })
  hl('Cursor',        { fg = c.black,     bg = c.brightpink })
  hl('CursorColumn',  { bg = c.offblack })
  hl('CursorLine',    { bg = c.offblack })
  hl('CursorLineNr',  { fg = c.midgray,   bold = true })
  hl('ErrorMsg',      { fg = c.white,     bg = c.darkred,    bold = true })
  hl('FoldColumn',    { fg = c.lightgray, bg = c.black })
  hl('Folded',        { fg = c.brown,     bg = c.black,      bold = true })
  hl('IncSearch',     { fg = c.white,     bg = c.lightgray })
  hl('LineNr',        { fg = c.midgray })
  hl('ModeMsg',       { fg = c.yellow })
  hl('MoreMsg',       { fg = c.yellow })
  hl('MsgArea',       { fg = c.yellow })
  hl('NonText',       { fg = c.lightgray })
  hl('Normal',        { fg = c.offwhite,  bg = c.black })
  hl('Pmenu',         { fg = c.white,     bg = c.darkpurple })
  hl('PmenuSel',      { fg = c.black,     bg = c.brightpink, bold = true })
  hl('PmenuSbar',     { bg = c.darkgray })
  hl('PmenuThumb',    { bg = c.lightgray })
  hl('Question',      { fg = c.blue })
  hl('Search',        { fg = c.white,     bg = c.lightgray })
  hl('SignColumn',    { bg = c.black })
  hl('SpecialKey',    { fg = c.lightgray })
  hl('SpellCap',      { fg = c.blue,      undercurl = true })
  hl('SpellBad',      { fg = c.darkred,   undercurl = true })
  hl('StatusLine',    { fg = c.pink,      bg = c.darkpurple })
  hl('StatusLineNC',  { fg = c.brightpink, bg = c.darkpurple })
  hl('TabLineFill',   { fg = c.pink,      bg = c.black })
  hl('TabLineSel',    { fg = c.black,     bg = c.darkgray })
  hl('Title',         { fg = c.pink })
  hl('Todo',          { fg = c.white,     bg = c.darkgray,   italic = true })
  hl('VertSplit',     { fg = c.darkpurple })
  hl('Visual',        { fg = c.brightpink, bg = c.darkgray })
  hl('WarningMsg',    { fg = c.red })
  hl('WildMenu',      { fg = c.black,     bg = c.cyan })
  hl('NormalFloat',   { fg = c.offwhite,  bg = c.floatbg })
  hl('FloatBorder',   { fg = c.red,       bg = c.floatbg })

  -- Diagnostics (sign-column letters/glyphs + virtual text)
  hl('DiagnosticError',     { fg = c.red })
  hl('DiagnosticWarn',      { fg = c.yellow })
  hl('DiagnosticInfo',      { fg = c.blue })
  hl('DiagnosticHint',      { fg = c.cyan })
  hl('DiagnosticSignError', { fg = c.red })
  hl('DiagnosticSignWarn',  { fg = c.yellow })
  hl('DiagnosticSignInfo',  { fg = c.blue })
  hl('DiagnosticSignHint',  { fg = c.cyan })

  -- Syntax
  hl('Boolean',       { fg = c.green })
  hl('Delimiter',     { fg = c.tan })
  hl('Character',     { fg = c.red })
  hl('Comment',       { fg = c.midgray,   italic = true })
  hl('Conceal',       { fg = c.brown,     bg = c.black })
  hl('Constant',      { fg = c.white })
  hl('Conditional',   { fg = c.green })
  hl('Constructor',   { fg = c.green })
  hl('Error',         { bg = c.darkred })
  hl('Exception',     { fg = c.green })
  hl('Function',      { fg = c.offwhite })
  hl('Identifier',    { fg = c.offwhite })
  hl('Include',       { fg = c.purple })
  hl('Keyword',       { fg = c.green })
  hl('Statement',     { fg = c.blue })
  hl('Operator',      { fg = c.cyan })
  hl('PreProc',       { fg = c.purple })
  hl('Define',        { fg = c.purple })
  hl('Macro',         { fg = c.purple })
  hl('Number',        { fg = c.yellow })
  hl('String',        { fg = c.orange })
  hl('Structure',     { fg = c.cyan })
  hl('Special',       { fg = c.brightpink })
  hl('Type',          { fg = c.blue })
  hl('Underlined',    { fg = c.blue })
  hl('MatchParen',    { fg = c.cyan,      bg = c.brightpink, bold = true })
  hl('Directory',     { fg = c.pink })

  -- [plugins] highlight groups owned by plugins
  -- hl('IblIndent',               { fg = c.indentline })
  -- hl('GitGutterAdd',            { fg = c.green })
  -- hl('GitGutterChange',         { fg = c.yellow })
  -- hl('GitGutterChangeDelete',   { fg = c.orange })
  -- hl('GitGutterDelete',         { fg = c.red })
  -- hl('NerdTreeCWD',             { fg = c.white })
  -- hl('NerdTreeFile',            { fg = c.purple })
  -- hl('NERDTree',                { bg = c.black })

  -- TreeSitter (legacy TS* groups)
  -- hl('TSAnnotation',      { fg = c.purple,   bold = true })
  -- hl('TSBoolean',         { fg = c.green })
  -- hl('TSCharacter',       { fg = c.orange })
  -- hl('TSComment',         { fg = c.midgray })
  -- hl('TSConditional',     { fg = c.green })
  -- hl('TSConstBuiltin',    { fg = c.green })
  -- hl('TSConstMacro',      { fg = c.purple })
  -- hl('TSConstant',        { fg = c.offwhite })
  -- hl('TSConstructor',     { fg = c.blue })
  -- hl('TSException',       { fg = c.green })
  -- hl('TSError',           {})
  -- hl('TSFloat',           { fg = c.yellow })
  -- hl('TSKeywordFunction', { fg = c.green })
  -- hl('TSKeywordOperator', { fg = c.green })
  -- hl('TSInclude',         { fg = c.purple })
  -- hl('TSKeyword',         { fg = c.green })
  -- hl('TSMethod',          { fg = c.white })
  -- hl('TSFuncBuiltin',     { fg = c.beige })
  -- hl('TSFuncMacro',       { fg = c.purple })
  -- hl('TSOperator',        { fg = c.cyan })
  -- hl('TSParameter',       { fg = c.offwhite })
  -- hl('TSProperty',        { fg = c.white })
  -- hl('TSPunctBracket',    { fg = c.tan })
  -- hl('TSPunctDelimiter',  { fg = c.tan })
  -- hl('TSPunctSpecial',    { fg = c.cyan })
  -- hl('TSRepeat',          { fg = c.green })
  -- hl('TSString',          { fg = c.orange })
  -- hl('TSStringEscape',    { fg = c.brown })
  -- hl('TSTag',             { fg = c.blue })
  -- hl('TSTagAttribute',    { fg = c.paleblue })
  -- hl('TSTagDelimiter',    { fg = c.tan })
  -- hl('TSTernary',         { fg = c.cyan })
  -- hl('TSTextReference',   { fg = c.yellow })
  -- hl('TSTitle',           { fg = c.pink })
  -- hl('TSType',            { fg = c.blue })
  -- hl('TSTypeBuiltin',     { fg = c.blue })
  -- hl('TSURI',             { fg = c.brown })
  -- hl('TSVariable',        { fg = c.offwhite })
  -- hl('TSVariableBuiltin', { fg = c.beige })

  -- Lang Overrides
  -- hl('pythonDecoratorName',          { fg = c.red })
  -- hl('pythonFunction',               { fg = c.white })
  hl('markdownBold',                 { fg = c.yellow,  bold = true })
  hl('markdownCode',                 { fg = c.cyan })
  hl('markdownCodeBlock',            { fg = c.cyan })
  hl('markdownCodeDelimiter',        { fg = c.cyan })
  hl('markdownHeadingDelimiter',     { fg = c.green })
  hl('markdownHeadingRule',          { fg = c.midgray })
  hl('markdownId',                   { fg = c.purple })
  hl('markdownItalic',               { fg = c.blue,    italic = true })
  hl('markdownListMarker',           { fg = c.orange })
  hl('markdownOrderedListMarker',    { fg = c.orange })
  hl('markdownRule',                 { fg = c.midgray })
  hl('markdownUrl',                  { fg = c.purple })
  hl('markdownUrlTitleDelimiter',    { fg = c.green })
  hl('typescriptUnaryOp',            { fg = c.cyan })
  hl('jsonCommentError',             { fg = c.darkgray })
  hl('jsonBoolean',                  { fg = c.green })

  -- Treesitter @ captures (built-in treesitter highlighting uses these too)
  hl('@type.qualifier',    { fg = c.green })
  hl('@type.builtin',      { fg = c.green })
  hl('@attribute.builtin', { fg = c.purple })
  hl('@variable.builtin',  { fg = c.offwhite })
end

-- =============================================================================
-- Plugins (was init.lua lazy setup + lua/plugins/*.lua) — ALL COMMENTED OUT
-- =============================================================================

-- Windows: nvim-treesitter compiles parsers with zig (installed via zvm).
-- Add it to PATH here so it works however nvim was launched.
-- if vim.fn.has 'win32' == 1 and vim.fn.executable 'zig' == 0 then
--   local zvm_bin = vim.fs.normalize '~/.zvm/bin'
--   if vim.fn.executable(zvm_bin .. '/zig.exe') == 1 then
--     vim.env.PATH = zvm_bin .. ';' .. vim.env.PATH
--   end
-- end

-- Set up the Lazy plugin manager
-- local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
-- if not (vim.uv or vim.loop).fs_stat(lazypath) then
--   local lazyrepo = 'https://github.com/folke/lazy.nvim.git'
--   local out = vim.fn.system {
--     'git',
--     'clone',
--     '--filter=blob:none',
--     '--branch=stable',
--     lazyrepo,
--     lazypath,
--   }
--   if vim.v.shell_error ~= 0 then
--     error('Error cloning lazy.nvim:\n' .. out)
--   end
-- end
-- vim.opt.rtp:prepend(lazypath)

-- require('lazy').setup({
--
--   -- ---- neotree -----------------------------------------------------
--   {
--     'nvim-neo-tree/neo-tree.nvim',
--     branch = 'v3.x',
--     dependencies = {
--       'nvim-lua/plenary.nvim',
--       'nvim-tree/nvim-web-devicons',
--       'MunifTanjim/nui.nvim',
--       {
--         '3rd/image.nvim', -- Optional image support in preview window: See `# Preview Mode` for more information
--         -- Windows: no kitty graphics in alacritty/psmux, and its luarocks build needs Lua 5.1
--         cond = vim.fn.has 'win32' == 0,
--         config = function()
--         require('image').setup({
--           backend = 'kitty', -- or 'ueberzug' if you're not on kitty terminal
--         })
--         end,
--       },
--       {
--         's1n7ax/nvim-window-picker',
--         version = '2.*',
--         config = function()
--           require('window-picker').setup {
--             filter_rules = {
--               include_current_win = false,
--               autoselect_one = true,
--               -- filter using buffer options
--               bo = {
--                 -- if the file type is one of following, the window will be ignored
--                 filetype = { 'neo-tree', 'neo-tree-popup', 'notify' },
--                 -- if the buffer type is one of following, the window will be ignored
--                 buftype = { 'terminal', 'quickfix' },
--               },
--             },
--           }
--         end,
--       },
--     },
--     config = function()
--       require('neo-tree').setup {
--         close_if_last_window = false, -- Close Neo-tree if it is the last window left in the tab
--         popup_border_style = 'rounded',
--         enable_git_status = true,
--         enable_diagnostics = true,
--         -- enable_normal_mode_for_inputs = false,                             -- Enable normal mode for input dialogs.
--         open_files_do_not_replace_types = { 'terminal', 'trouble', 'qf' }, -- when opening files, do not use windows containing these filetypes or buftypes
--         sort_case_insensitive = false, -- used when sorting files and directories in the tree
--         sort_function = nil, -- use a custom function for sorting files and directories in the tree
--         -- sort_function = function (a,b)
--         --       if a.type == b.type then
--         --           return a.path > b.path
--         --       else
--         --           return a.type > b.type
--         --       end
--         --   end , -- this sorts files and directories descendantly
--         default_component_configs = {
--           container = {
--             enable_character_fade = true,
--           },
--           indent = {
--             indent_size = 2,
--             padding = 1, -- extra padding on left hand side
--             -- indent guides
--             with_markers = true,
--             indent_marker = '│',
--             last_indent_marker = '└',
--             highlight = 'NeoTreeIndentMarker',
--             -- expander config, needed for nesting files
--             with_expanders = nil, -- if nil and file nesting is enabled, will enable expanders
--             expander_collapsed = '',
--             expander_expanded = '',
--             expander_highlight = 'NeoTreeExpander',
--           },
--           icon = {
--             folder_closed = '',
--             folder_open = '',
--             folder_empty = '󰜌',
--             -- The next two settings are only a fallback, if you use nvim-web-devicons and configure default icons there
--             -- then these will never be used.
--             default = '*',
--             highlight = 'NeoTreeFileIcon',
--           },
--           modified = {
--             symbol = '[+]',
--             highlight = 'NeoTreeModified',
--           },
--           name = {
--             trailing_slash = false,
--             use_git_status_colors = true,
--             highlight = 'NeoTreeFileName',
--           },
--           git_status = {
--             symbols = {
--               -- Change type
--               added = '', -- or "✚", but this is redundant info if you use git_status_colors on the name
--               modified = '', -- or "", but this is redundant info if you use git_status_colors on the name
--               deleted = '✖', -- this can only be used in the git_status source
--               renamed = '󰁕', -- this can only be used in the git_status source
--               -- Status type
--               untracked = '',
--               ignored = '',
--               unstaged = '󰄱',
--               staged = '',
--               conflict = '',
--             },
--           },
--           -- If you don't want to use these columns, you can set `enabled = false` for each of them individually
--           file_size = {
--             enabled = true,
--             required_width = 64, -- min width of window required to show this column
--           },
--           type = {
--             enabled = true,
--             required_width = 122, -- min width of window required to show this column
--           },
--           last_modified = {
--             enabled = true,
--             required_width = 88, -- min width of window required to show this column
--           },
--           created = {
--             enabled = true,
--             required_width = 110, -- min width of window required to show this column
--           },
--           symlink_target = {
--             enabled = false,
--           },
--         },
--         -- A list of functions, each representing a global custom command
--         -- that will be available in all sources (if not overridden in `opts[source_name].commands`)
--         -- see `:h neo-tree-custom-commands-global`
--         commands = {},
--         window = {
--           position = 'left',
--           width = 40,
--           mapping_options = {
--             noremap = true,
--             nowait = true,
--           },
--           mappings = {
--             ['<space>'] = {
--               'toggle_node',
--               nowait = false, -- disable `nowait` if you have existing combos starting with this char that you want to use
--             },
--             ['<2-LeftMouse>'] = 'open',
--             ['<cr>'] = 'open',
--             ['<esc>'] = 'cancel', -- close preview or floating neo-tree window
--             ['P'] = { 'toggle_preview', config = { use_float = true } },
--             ['l'] = 'open',
--             ['h'] = 'close_node',
--             ['S'] = 'open_split',
--             ['s'] = 'open_vsplit',
--             -- ["S"] = "split_with_window_picker",
--             -- ["s"] = "vsplit_with_window_picker",
--             ['t'] = 'open_tabnew',
--             -- ["<cr>"] = "open_drop",
--             -- ["t"] = "open_tab_drop",
--             ['w'] = 'open_with_window_picker',
--             --["P"] = "toggle_preview", -- enter preview mode, which shows the current node without focusing
--             ['C'] = 'close_node',
--             -- ['C'] = 'close_all_subnodes',
--             ['z'] = 'close_all_nodes',
--             --["Z"] = "expand_all_nodes",
--             ['a'] = {
--               'add',
--               -- this command supports BASH style brace expansion ("x{a,b,c}" -> xa,xb,xc). see `:h neo-tree-file-actions` for details
--               -- some commands may take optional config options, see `:h neo-tree-mappings` for details
--               config = {
--                 show_path = 'none', -- "none", "relative", "absolute"
--               },
--             },
--             ['A'] = 'add_directory', -- also accepts the optional config.show_path option like "add". this also supports BASH style brace expansion.
--             ['d'] = 'delete',
--             ['r'] = 'rename',
--             ['y'] = 'copy_to_clipboard',
--             ['x'] = 'cut_to_clipboard',
--             ['p'] = 'paste_from_clipboard',
--             ['c'] = 'copy', -- takes text input for destination, also accepts the optional config.show_path option like "add":
--             -- ["c"] = {
--             --  "copy",
--             --  config = {
--             --    show_path = "none" -- "none", "relative", "absolute"
--             --  }
--             --}
--             ['m'] = 'move', -- takes text input for destination, also accepts the optional config.show_path option like "add".
--             ['q'] = 'close_window',
--             ['R'] = 'refresh',
--             ['?'] = 'show_help',
--             ['<'] = 'prev_source',
--             ['>'] = 'next_source',
--             ['i'] = 'show_file_details',
--           },
--         },
--         nesting_rules = {},
--         filesystem = {
--           filtered_items = {
--             visible = false, -- when true, they will just be displayed differently than normal items
--             hide_dotfiles = false,
--             hide_gitignored = false,
--             hide_hidden = false, -- only works on Windows for hidden files/directories
--             hide_by_name = {
--               '.DS_Store',
--               'thumbs.db',
--               'node_modules',
--               '__pycache__',
--               '.virtual_documents',
--               '.git',
--               '.python-version',
--               '.venv',
--             },
--             hide_by_pattern = { -- uses glob style patterns
--               --"*.meta",
--               --"*/src/*/tsconfig.json",
--             },
--             always_show = { -- remains visible even if other settings would normally hide it
--               --".gitignored",
--             },
--             never_show = { -- remains hidden even if visible is toggled to true, this overrides always_show
--               --".DS_Store",
--               --"thumbs.db"
--             },
--             never_show_by_pattern = { -- uses glob style patterns
--               --".null-ls_*",
--             },
--           },
--           follow_current_file = {
--             enabled = false, -- This will find and focus the file in the active buffer every time
--             --               -- the current file is changed while the tree is open.
--             leave_dirs_open = false, -- `false` closes auto expanded dirs, such as with `:Neotree reveal`
--           },
--           group_empty_dirs = false, -- when true, empty folders will be grouped together
--           hijack_netrw_behavior = 'open_default', -- netrw disabled, opening a directory opens neo-tree
--           -- in whatever position is specified in window.position
--           -- "open_current",  -- netrw disabled, opening a directory opens within the
--           -- window like netrw would, regardless of window.position
--           -- "disabled",    -- netrw left alone, neo-tree does not handle opening dirs
--           use_libuv_file_watcher = false, -- This will use the OS level file watchers to detect changes
--           -- instead of relying on nvim autocmd events.
--           window = {
--             mappings = {
--               ['<bs>'] = 'navigate_up',
--               ['u'] = 'navigate_up',
--               ['.'] = 'set_root',
--               ['H'] = 'toggle_hidden',
--               ['/'] = 'fuzzy_finder',
--               ['D'] = 'fuzzy_finder_directory',
--               ['#'] = 'fuzzy_sorter', -- fuzzy sorting using the fzy algorithm
--               -- ["D"] = "fuzzy_sorter_directory",
--               ['f'] = 'filter_on_submit',
--               ['<c-x>'] = 'clear_filter',
--               ['[g'] = 'prev_git_modified',
--               [']g'] = 'next_git_modified',
--               ['o'] = {
--                 'show_help',
--                 nowait = false,
--                 config = { title = 'Order by', prefix_key = 'o' },
--               },
--               ['oc'] = { 'order_by_created', nowait = false },
--               ['od'] = { 'order_by_diagnostics', nowait = false },
--               ['og'] = { 'order_by_git_status', nowait = false },
--               ['om'] = { 'order_by_modified', nowait = false },
--               ['on'] = { 'order_by_name', nowait = false },
--               ['os'] = { 'order_by_size', nowait = false },
--               ['ot'] = { 'order_by_type', nowait = false },
--             },
--             fuzzy_finder_mappings = { -- define keymaps for filter popup window in fuzzy_finder_mode
--               ['<down>'] = 'move_cursor_down',
--               ['<C-n>'] = 'move_cursor_down',
--               ['<up>'] = 'move_cursor_up',
--               ['<C-p>'] = 'move_cursor_up',
--             },
--           },
--
--           commands = {}, -- Add a custom command or override a global one using the same function name
--         },
--         buffers = {
--           follow_current_file = {
--             enabled = true, -- This will find and focus the file in the active buffer every time
--             --              -- the current file is changed while the tree is open.
--             leave_dirs_open = false, -- `false` closes auto expanded dirs, such as with `:Neotree reveal`
--           },
--           group_empty_dirs = true, -- when true, empty folders will be grouped together
--           show_unloaded = true,
--           window = {
--             mappings = {
--               ['bd'] = 'buffer_delete',
--               ['<bs>'] = 'navigate_up',
--               ['u'] = 'navigate_up',
--               ['.'] = 'set_root',
--               ['o'] = {
--                 'show_help',
--                 nowait = false,
--                 config = { title = 'Order by', prefix_key = 'o' },
--               },
--               ['oc'] = { 'order_by_created', nowait = false },
--               ['od'] = { 'order_by_diagnostics', nowait = false },
--               ['om'] = { 'order_by_modified', nowait = false },
--               ['on'] = { 'order_by_name', nowait = false },
--               ['os'] = { 'order_by_size', nowait = false },
--               ['ot'] = { 'order_by_type', nowait = false },
--             },
--           },
--         },
--         git_status = {
--           window = {
--             position = 'float',
--             mappings = {
--               ['A'] = 'git_add_all',
--               ['gu'] = 'git_unstage_file',
--               ['ga'] = 'git_add_file',
--               ['gr'] = 'git_revert_file',
--               ['gc'] = 'git_commit',
--               ['gp'] = 'git_push',
--               ['gg'] = 'git_commit_and_push',
--               ['o'] = {
--                 'show_help',
--                 nowait = false,
--                 config = { title = 'Order by', prefix_key = 'o' },
--               },
--               ['oc'] = { 'order_by_created', nowait = false },
--               ['od'] = { 'order_by_diagnostics', nowait = false },
--               ['om'] = { 'order_by_modified', nowait = false },
--               ['on'] = { 'order_by_name', nowait = false },
--               ['os'] = { 'order_by_size', nowait = false },
--               ['ot'] = { 'order_by_type', nowait = false },
--             },
--           },
--         },
--       }
--
--       vim.cmd [[nnoremap \ :Neotree reveal<cr>]]
--       vim.keymap.set(
--         'n',
--         '<M-1>',
--         ':Neotree toggle position=left<CR>',
--         { noremap = true, silent = true }
--       )
--       vim.keymap.set(
--         'n',
--         '<leader>ngs',
--         ':Neotree float git_status<CR>',
--         { noremap = true, silent = true }
--       ) -- open git status window
--     end,
--   },
--
--   -- ---- bufferline --------------------------------------------------
--   { enabled = false, -- was disabled in nvimlua
--     'akinsho/bufferline.nvim',
--     dependencies = {
--       'moll/vim-bbye',
--       'nvim-tree/nvim-web-devicons',
--     },
--     config = function()
--       require('bufferline').setup {
--         options = {
--           mode = 'buffers', -- set to "tabs" to only show tabpages instead
--           themable = true, -- allows highlight groups to be overriden i.e. sets highlights as default
--           numbers = 'none', -- | "ordinal" | "buffer_id" | "both" | function({ ordinal, id, lower, raise }): string,
--           close_command = 'Bdelete! %d', -- can be a string | function, see "Mouse actions"
--           buffer_close_icon = '✗',
--           close_icon = '✗',
--           path_components = 1, -- Show only the file name without the directory
--           modified_icon = '●',
--           left_trunc_marker = '',
--           right_trunc_marker = '',
--           max_name_length = 30,
--           max_prefix_length = 30, -- prefix used when a buffer is de-duplicated
--           tab_size = 21,
--           diagnostics = false,
--           diagnostics_update_in_insert = false,
--           color_icons = true,
--           show_buffer_icons = true,
--           show_buffer_close_icons = true,
--           show_close_icon = true,
--           persist_buffer_sort = true, -- whether or not custom sorted buffers should persist
--           separator_style = { '│', '│' }, -- | "thick" | "thin" | { 'any', 'any' },
--           enforce_regular_tabs = true,
--           always_show_bufferline = true,
--           show_tab_indicators = false,
--           indicator = {
--             -- icon = '▎', -- this should be omitted if indicator style is not 'icon'
--             style = 'none', -- Options: 'icon', 'underline', 'none'
--           },
--           icon_pinned = '󰐃',
--           minimum_padding = 0,
--           maximum_padding = 1,
--           maximum_length = 15,
--           sort_by = 'insert_at_end',
--         },
--         highlights = {
--           separator = {
--             fg = '#434C5E',
--           },
--           buffer_selected = {
--             bold = true,
--             italic = false,
--           },
--           -- separator_selected = {},
--           -- tab_selected = {},
--           -- background = {},
--           -- indicator_selected = {},
--           -- fill = {},
--         },
--       }
--     end,
--   },
--
--   -- ---- lualine -----------------------------------------------------
--   {
--     'nvim-lualine/lualine.nvim',
--     config = function()
--       local c = colors
--
--       local theme = {
--         normal = {
--           a = { fg = c.black, bg = c.brightpink, gui = 'bold' },
--           b = { fg = c.offwhite, bg = c.darkpurple },
--           c = { fg = c.lightgray, bg = c.darkpurple },
--         },
--         inactive = {
--           a = { fg = c.midgray, bg = c.darkpurple },
--           b = { fg = c.midgray, bg = c.darkpurple },
--           c = { fg = c.midgray, bg = c.darkpurple },
--         },
--       }
--
--       local buffers = {
--         'buffers',
--         show_filename_only = true,
--         show_modified_status = true,
--         buffers_color = {
--           active = { fg = c.yellow, bg = c.darkpurple, gui = 'bold' },
--           inactive = { fg = c.midgray, bg = c.darkpurple },
--         },
--       }
--
--       require('lualine').setup {
--         options = {
--           icons_enabled = true,
--           theme = theme,
--           section_separators = { left = '', right = '' },
--           component_separators = { left = '', right = '' },
--           disabled_filetypes = { 'alpha', 'neo-tree' },
--           always_divide_middle = true,
--         },
--         sections = {
--           lualine_a = {},
--           lualine_b = {},
--           lualine_c = { buffers },
--           lualine_x = { 'filetype', 'progress', 'location' },
--           lualine_y = {},
--           lualine_z = {},
--         },
--         inactive_sections = {
--           lualine_a = {},
--           lualine_b = {},
--           lualine_c = { buffers },
--           lualine_x = { 'filetype', 'progress', 'location' },
--           lualine_y = {},
--           lualine_z = {},
--         },
--         tabline = {},
--         extensions = { 'fugitive' },
--       }
--     end,
--   },
--
--   -- ---- treesitter --------------------------------------------------
--   { -- Highlight, edit, and navigate code
--     'nvim-treesitter/nvim-treesitter',
--     branch = 'master',
--     build = ':TSUpdate',
--     main = 'nvim-treesitter.configs',
--     -- [[ Configure Treesitter ]] See `:help nvim-treesitter`
--     opts = {
--       ensure_installed = {
--         'bash',
--         'cmake',
--         'cpp',
--         'css',
--         'csv',
--         'dockerfile',
--         'git_config',
--         'git_rebase',
--         'gitcommit',
--         'gitignore',
--         'go',
--         'gomod',
--         'gosum',
--         'graphql',
--         'groovy',
--         'haskell',
--         'helm',
--         'html',
--         'java',
--         'javascript',
--         'jinja',
--         'json',
--         'kconfig',
--         'lua',
--         'make',
--         'markdown',
--         'markdown_inline',
--         'promql',
--         'python',
--         'purescript',
--         'regex',
--         'rust',
--         'scala',
--         'sql',
--         'terraform',
--         'toml',
--         'tsx',
--         'typescript',
--         'vim',
--         'vimdoc',
--         'yaml',
--         'zig',
--       },
--       -- Autoinstall languages that are not installed
--       auto_install = true,
--       highlight = {
--         enable = true,
--         -- Some languages depend on vim's regex highlighting system (such as Ruby) for indent rules.
--         --  If you are experiencing weird indenting issues, add the language to
--         --  the list of additional_vim_regex_highlighting and disabled languages for indent.
--         additional_vim_regex_highlighting = { 'ruby' },
--       },
--       indent = { enable = true, disable = { 'ruby' } },
--     },
--   -- Workaround: in Neovim 0.12, treesitter match captures return lists of nodes
--   -- instead of single nodes. nvim-treesitter directives (set-lang-from-info-string! etc.)
--   -- don't handle this, causing a crash. Unwrap single-element lists transparently.
--   -- allows for treesitter to handle language blocks inside markdown files like so:
--   -- ```lang
--   -- val x = 4
--   -- ```
--     config = function(_, opts)
--       local _orig_get_node_text = vim.treesitter.get_node_text
--       vim.treesitter.get_node_text = function(node, source, node_opts)
--         if type(node) == "table" then node = node[1] end
--         if not node then return "" end
--         return _orig_get_node_text(node, source, node_opts)
--       end
--       require('nvim-treesitter.configs').setup(opts)
--     end,
--     -- There are additional nvim-treesitter modules that you can use to interact
--     -- with nvim-treesitter. You should go explore a few and see what interests you:
--     --
--     --    - Incremental selection: Included, see `:help nvim-treesitter-incremental-selection-mod`
--     --    - Show your current context: https://github.com/nvim-treesitter/nvim-treesitter-context
--     --    - Treesitter + textobjects: https://github.com/nvim-treesitter/nvim-treesitter-textobjects
--   },
--
--   -- ---- treesitter-textobjects --------------------------------------
--   {
--     'nvim-treesitter/nvim-treesitter-textobjects',
--     branch = 'main',
--     dependencies = { 'nvim-treesitter/nvim-treesitter' },
--     config = function()
--       require('nvim-treesitter-textobjects').setup {
--         select = { lookahead = true },
--         move = { set_jumps = true },
--       }
--
--       vim.keymap.set({ 'x', 'o' }, 'af', function()
--         require('nvim-treesitter-textobjects.select').select_textobject('@function.outer', 'textobjects')
--       end)
--       vim.keymap.set({ 'x', 'o' }, 'if', function()
--         require('nvim-treesitter-textobjects.select').select_textobject('@function.inner', 'textobjects')
--       end)
--       vim.keymap.set({ 'x', 'o' }, 'ac', function()
--         require('nvim-treesitter-textobjects.select').select_textobject('@class.outer', 'textobjects')
--       end)
--       vim.keymap.set({ 'x', 'o' }, 'ic', function()
--         require('nvim-treesitter-textobjects.select').select_textobject('@class.inner', 'textobjects')
--       end)
--
--       vim.keymap.set({ 'n', 'x', 'o' }, ']f', function()
--         require('nvim-treesitter-textobjects.move').goto_next_start('@function.outer', 'textobjects')
--       end)
--       vim.keymap.set({ 'n', 'x', 'o' }, '[f', function()
--         require('nvim-treesitter-textobjects.move').goto_previous_start('@function.outer', 'textobjects')
--       end)
--     end,
--   },
--
--   -- ---- telescope ---------------------------------------------------
--   {
--     'nvim-telescope/telescope.nvim',
--     event = 'VimEnter',
--     -- branch = '0.1.x',
--     branch = 'master',
--     dependencies = {
--       'nvim-lua/plenary.nvim',
--       { -- If encountering errors, see telescope-fzf-native README for installation instructions
--         'nvim-telescope/telescope-fzf-native.nvim',
--
--         -- `build` is used to run some command when the plugin is installed/updated.
--         -- This is only run then, not every time Neovim starts up.
--         -- `make` on mac/linux; Windows usually has no make, so fall back to cmake.
--         build = vim.fn.executable 'make' == 1 and 'make'
--           or 'cmake -S. -Bbuild -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release',
--
--         -- `cond` is a condition used to determine whether this plugin should be
--         -- installed and loaded (needs make or cmake, plus a C compiler).
--         cond = function()
--           return vim.fn.executable 'make' == 1 or vim.fn.executable 'cmake' == 1
--         end,
--       },
--       { 'nvim-telescope/telescope-ui-select.nvim' },
--
--       -- Useful for getting pretty icons, but requires a Nerd Font.
--       { 'nvim-tree/nvim-web-devicons', enabled = vim.g.have_nerd_font },
--     },
--     config = function()
--       -- Telescope is a fuzzy finder that comes with a lot of different things that
--       -- it can fuzzy find! It's more than just a "file finder", it can search
--       -- many different aspects of Neovim, your workspace, LSP, and more!
--       --
--       -- The easiest way to use Telescope, is to start by doing something like:
--       --  :Telescope help_tags
--       --
--       -- After running this command, a window will open up and you're able to
--       -- type in the prompt window. You'll see a list of `help_tags` options and
--       -- a corresponding preview of the help.
--       --
--       -- Two important keymaps to use while in Telescope are:
--       --  - Insert mode: <c-/>
--       --  - Normal mode: ?
--       --
--       -- This opens a window that shows you all of the keymaps for the current
--       -- Telescope picker. This is really useful to discover what Telescope can
--       -- do as well as how to actually do it!
--
--       -- [[ Configure Telescope ]]
--       -- See `:help telescope` and `:help telescope.setup()`
--       require('telescope').setup {
--         -- You can put your default mappings / updates / etc. in here
--         --  All the info you're looking for is in `:help telescope.setup()`
--         defaults = {
--           preview = { treesitter = true },
--           layout_strategy = 'vertical',
--           layout_config = {
--             vertical = { preview_cutoff = 1, preview_height = 0.6 },
--           },
--           mappings = {
--             i = {
--               -- ['<C-k>'] = require('telescope.actions').move_selection_previous,
--               -- ['<C-j>'] = require('telescope.actions').move_selection_next,
--               -- ['<C-l>'] = require('telescope.actions').select_default,
--               ['<A-;>'] = require('telescope.actions').select_default,
--               -- Reverse the default Tab / Shift-Tab directions:
--               -- Tab moves backward (up), Shift-Tab moves forward (down).
--               ['<Tab>'] = require('telescope.actions').move_selection_next,
--               ['<S-Tab>'] = require('telescope.actions').move_selection_previous,
--
--               -- ['<Tab>'] = require('telescope.actions').toggle_selection
--               --   + require('telescope.actions').move_selection_better,
--               -- ['<S-Tab>'] = require('telescope.actions').toggle_selection
--               --   + require('telescope.actions').move_selection_worse,
--             },
--           },
--         },
--         pickers = {
--           find_files = {
--             file_ignore_patterns = { 'node_modules', '%.git/', '%.venv' },
--             hidden = true,
--           },
--           live_grep = {
--             file_ignore_patterns = { 'node_modules', '%.git/', '%.venv' },
--             additional_args = function(_)
--               return { '--hidden' }
--             end,
--           },
--         },
--         extensions = {
--           ['ui-select'] = {
--             require('telescope.themes').get_dropdown(),
--           },
--         },
--       }
--
--       -- Enable Telescope extensions if they are installed
--       pcall(require('telescope').load_extension, 'fzf')
--       pcall(require('telescope').load_extension, 'ui-select')
--
--       -- See `:help telescope.builtin`
--       local builtin = require 'telescope.builtin'
--       vim.keymap.set('n', '<leader>sh', builtin.help_tags, { desc = '[S]earch [H]elp' })
--       vim.keymap.set('n', '<leader>sk', builtin.keymaps, { desc = '[S]earch [K]eymaps' })
--       vim.keymap.set('n', '<leader>sf', builtin.find_files, { desc = '[S]earch [F]iles' })
--       vim.keymap.set(
--         'n',
--         '<leader>ss',
--         builtin.builtin,
--         { desc = '[S]earch [S]elect Telescope' }
--       )
--       vim.keymap.set(
--         'n',
--         '<leader>sw',
--         builtin.grep_string,
--         { desc = '[S]earch current [W]ord' }
--       )
--       vim.keymap.set(
--         'n',
--         '<leader>sg',
--         builtin.live_grep,
--         { desc = '[S]earch by [G]rep' }
--       )
--       vim.keymap.set(
--         'n',
--         '<leader>sd',
--         builtin.diagnostics,
--         { desc = '[S]earch [D]iagnostics' }
--       )
--       vim.keymap.set('n', '<leader>sr', builtin.resume, { desc = '[S]earch [R]esume' })
--       vim.keymap.set(
--         'n',
--         '<leader>s.',
--         builtin.oldfiles,
--         { desc = '[S]earch Recent Files ("." for repeat)' }
--       )
--       vim.keymap.set(
--         'n',
--         '<leader><leader>',
--         builtin.buffers,
--         { desc = '[ ] Find existing buffers' }
--       )
--
--       vim.keymap.set('n', '<leader>sb', function()
--         builtin.current_buffer_fuzzy_find(require('telescope.themes').get_dropdown {
--           winblend = 10,
--           previewer = false,
--         })
--       end, { desc = '[F]uzzy search current [B]uffer' })
--
--       -- It's also possible to pass additional configuration options.
--       --  See `:help telescope.builtin.live_grep()` for information about particular keys
--       vim.keymap.set('n', '<leader>s/', function()
--         builtin.live_grep {
--           grep_open_files = true,
--           prompt_title = 'Live Grep in Open Files',
--         }
--       end, { desc = '[S]earch [/] in Open Files' })
--     end,
--   },
--
--   -- ---- lsp ---------------------------------------------------------
--   {
--     'neovim/nvim-lspconfig',
--     dependencies = {
--       -- Automatically install LSPs and related tools to stdpath for Neovim
--       { 'mason-org/mason.nvim', config = true }, -- NOTE: Must be loaded before dependants
--       -- mason-lspconfig:
--       -- - Bridges the gap between LSP config names (e.g. "lua_ls") and actual Mason package names (e.g. "lua-language-server").
--       -- - Used here only to allow specifying language servers by their LSP name (like "lua_ls") in `ensure_installed`.
--       -- - It does not auto-configure servers — we use vim.lsp.config() + vim.lsp.enable() explicitly for full control.
--       'mason-org/mason-lspconfig.nvim',
--       -- mason-tool-installer:
--       -- - Installs LSPs, linters, formatters, etc. by their Mason package name.
--       -- - We use it to ensure all desired tools are present.
--       -- - The `ensure_installed` list works with mason-lspconfig to resolve LSP names like "lua_ls".
--       'WhoIsSethDaniel/mason-tool-installer.nvim',
--
--       -- Useful status updates for LSP.
--       -- {
--       --   'j-hui/fidget.nvim',
--       --   opts = {
--       --     notification = {
--       --       window = {
--       --         winblend = 0, -- Background color opacity in the notification window
--       --       },
--       --     },
--       --   },
--       -- },
--
--       -- Allows extra capabilities provided by nvim-cmp
--       'hrsh7th/cmp-nvim-lsp',
--     },
--     config = function()
--       vim.api.nvim_create_autocmd('LspAttach', {
--         group = vim.api.nvim_create_augroup('kickstart-lsp-attach', { clear = true }),
--         callback = function(event)
--           -- Create a function that lets us more easily define mappings specific
--           -- for LSP related items. It sets the mode, buffer and description for us each time.
--           local map = function(keys, func, desc, mode)
--             mode = mode or 'n'
--             vim.keymap.set(
--               mode,
--               keys,
--               func,
--               { buffer = event.buf, desc = 'LSP: ' .. desc }
--             )
--           end
--
--           -- Jump to the definition of the word under your cursor.
--           --  This is where a variable was first declared, or where a function is defined, etc.
--           --  To jump back, press <C-t>.
--           map('gd', require('telescope.builtin').lsp_definitions, '[G]oto [D]efinition')
--
--           -- Find references for the word under your cursor.
--           map('gr', require('telescope.builtin').lsp_references, '[G]oto [R]eferences')
--
--           -- Jump to the implementation of the word under your cursor.
--           --  Useful when your language has ways of declaring types without an actual implementation.
--           map(
--             'gI',
--             require('telescope.builtin').lsp_implementations,
--             '[G]oto [I]mplementation'
--           )
--
--           -- Jump to the type of the word under your cursor.
--           --  Useful when you're not sure what type a variable is and you want to see
--           --  the definition of its *type*, not where it was *defined*.
--           map(
--             '<leader>D',
--             require('telescope.builtin').lsp_type_definitions,
--             'Type [D]efinition'
--           )
--
--           -- Fuzzy find all the symbols in your current document.
--           --  Symbols are things like variables, functions, types, etc.
--           map(
--             '<leader>fs',
--             require('telescope.builtin').lsp_document_symbols,
--             '[D]ocument [S]ymbols'
--           )
--
--           -- Fuzzy find all the symbols in your current workspace.
--           --  Similar to document symbols, except searches over your entire project.
--           map(
--             '<leader>ws',
--             require('telescope.builtin').lsp_dynamic_workspace_symbols,
--             '[W]orkspace [S]ymbols'
--           )
--
--           -- Rename the variable under your cursor.
--           --  Most Language Servers support renaming across files, etc.
--           map('<leader>rn', vim.lsp.buf.rename, '[R]e[n]ame')
--
--           -- Execute a code action, usually your cursor needs to be on top of an error
--           -- or a suggestion from your LSP for this to activate.
--           map('<leader>ca', vim.lsp.buf.code_action, '[C]ode [A]ction', { 'n', 'x' })
--
--           -- WARN: This is not Goto Definition, this is Goto Declaration.
--           --  For example, in C this would take you to the header.
--           map('gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
--
--           -- Document highlight: when cursor rests on a symbol, LSP highlights all
--           -- other references to that symbol in the buffer. Disabled for now.
--           local client = vim.lsp.get_client_by_id(event.data.client_id)
--
--           -- Highlighting precedence: prefer treesitter, fall back to semantic
--           -- tokens. LSP semantic tokens normally override treesitter, so when a
--           -- treesitter parser exists for this buffer we stop the server's tokens
--           -- and let treesitter highlight it (see colors/meeahmi.lua). Buffers
--           -- with no parser keep their semantic tokens.
--           if client and client.server_capabilities.semanticTokensProvider then
--             local has_parser, parser = pcall(vim.treesitter.get_parser, event.buf)
--             if has_parser and parser then
--               vim.lsp.semantic_tokens.enable(false, { bufnr = event.buf })
--             end
--           end
--           -- if
--           --   client
--           --   and client:supports_method(
--           --     vim.lsp.protocol.Methods.textDocument_documentHighlight
--           --   )
--           -- then
--           --   local highlight_augroup =
--           --     vim.api.nvim_create_augroup('kickstart-lsp-highlight', { clear = false })
--           --   vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
--           --     buffer = event.buf,
--           --     group = highlight_augroup,
--           --     callback = vim.lsp.buf.document_highlight,
--           --   })
--           --   vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
--           --     buffer = event.buf,
--           --     group = highlight_augroup,
--           --     callback = vim.lsp.buf.clear_references,
--           --   })
--           --   vim.api.nvim_create_autocmd('LspDetach', {
--           --     group = vim.api.nvim_create_augroup(
--           --       'kickstart-lsp-detach',
--           --       { clear = true }
--           --     ),
--           --     callback = function(event2)
--           --       vim.lsp.buf.clear_references()
--           --       vim.api.nvim_clear_autocmds {
--           --         group = 'kickstart-lsp-highlight',
--           --         buffer = event2.buf,
--           --       }
--           --     end,
--           --   })
--           -- end
--
--           -- The following code creates a keymap to toggle inlay hints in your
--           -- code, if the language server you are using supports them
--           if
--             client
--             and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint)
--           then
--             map('<leader>th', function()
--               vim.lsp.inlay_hint.enable(
--                 not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf }
--               )
--             end, '[T]oggle Inlay [H]ints')
--           end
--         end,
--       })
--
--       -- LSP servers and clients are able to communicate to each other what features they support.
--       -- By default, Neovim doesn't support everything that is in the LSP specification.
--       -- When you add nvim-cmp, luasnip, etc. Neovim now has *more* capabilities.
--       -- So, we create new capabilities with nvim cmp, and then broadcast that to the servers.
--       local capabilities = vim.lsp.protocol.make_client_capabilities()
--       capabilities = vim.tbl_deep_extend(
--         'force',
--         capabilities,
--         require('cmp_nvim_lsp').default_capabilities()
--       )
--
--       -- Enable the following language servers
--       --
--       -- Add any additional override configuration in the following tables. Available keys are:
--       -- - cmd (table): Override the default command used to start the server
--       -- - filetypes (table): Override the default list of associated filetypes for the server
--       -- - capabilities (table): Override fields in capabilities. Can be used to disable certain LSP features.
--       -- - settings (table): Override the default settings passed when initializing the server.
--       --
--       -- :LSP <server_name> -> config name
--
--       local servers = {
--         clangd = {},
--         -- cssls = {},
--         dockerls = {},
--         gopls = {},
--         html = {},
--         -- hls = {},
--         hls = vim.fn.has('win32') == 0 and {} or nil,
--         -- jsonls = {},
--         lua_ls = {
--           settings = {
--             Lua = {
--               completion = {
--                 callSnippet = 'Replace',
--               },
--               runtime = { version = 'LuaJIT' },
--               workspace = {
--                 checkThirdParty = false,
--                 library = vim.api.nvim_get_runtime_file('', true),
--               },
--               diagnostics = {
--                 globals = { 'vim' },
--                 disable = { 'missing-fields' },
--               },
--               format = {
--                 enable = false,
--               },
--             },
--           },
--         },
--         -- pylsp = {
--         --   settings = {
--         --     pylsp = {
--         --       plugins = {
--         --         pyflakes = { enabled = false },
--         --         pycodestyle = { enabled = false },
--         --         autopep8 = { enabled = false },
--         --         yapf = { enabled = false },
--         --         mccabe = { enabled = false },
--         --         pylsp_mypy = { enabled = false },
--         --         pylsp_black = { enabled = false },
--         --         pylsp_isort = { enabled = false },
--         --       },
--         --     },
--         --   },
--         -- },
--         pyright = {},
--         ruff = {},
--         rust_analyzer = {},
--         sqlls = {},
--         terraformls = {},
--         ts_ls = {},
--         -- tsserver = {},
--         yamlls = {},
--         zls = {}, -- Zig (provides completion + `zig fmt` formatting via LSP)
--       }
--
--       -- Ensure the servers and tools above are installed
--       local ensure_installed = vim.tbl_keys(servers or {})
--       vim.list_extend(ensure_installed, {
--         'stylua', -- Used to format Lua code
--         'debugpy', -- Python DAP adapter, used by nvim-dap
--       })
--       require('mason-tool-installer').setup { ensure_installed = ensure_installed }
--
--       for server, cfg in pairs(servers) do
--         -- For each LSP server (cfg), we merge:
--         -- 1. A fresh empty table (to avoid mutating capabilities globally)
--         -- 2. Your capabilities object with Neovim + cmp features
--         -- 3. Any server-specific cfg.capabilities if defined in `servers`
--         cfg.capabilities =
--           vim.tbl_deep_extend('force', {}, capabilities, cfg.capabilities or {})
--
--         vim.lsp.config(server, cfg)
--         vim.lsp.enable(server)
--       end
--     end,
--   },
--
--   -- ---- conform -----------------------------------------------------
--   {
--     'stevearc/conform.nvim',
--     event = { 'BufReadPre', 'BufNewFile' },
--     opts = {
--       formatters_by_ft = {
--         lua = { 'stylua' },
--         python = { 'ruff_format' },
--         rust = { 'rustfmt', lsp_format = 'fallback' },
--         -- prettier for web-ish filetypes (stop after first available)
--         javascript = { 'prettier', stop_after_first = true },
--         javascriptreact = { 'prettier', stop_after_first = true },
--         typescript = { 'prettier', stop_after_first = true },
--         typescriptreact = { 'prettier', stop_after_first = true },
--         html = { 'prettier', stop_after_first = true },
--         json = { 'prettier', stop_after_first = true },
--         yaml = { 'prettier', stop_after_first = true },
--         markdown = { 'prettier', stop_after_first = true },
--         -- shell / infra / go
--         sh = { 'shfmt' },
--         bash = { 'shfmt' },
--         terraform = { 'terraform_fmt' },
--         tf = { 'terraform_fmt' },
--         go = { 'gofumpt' },
--       },
--       formatters = {
--         shfmt = {
--           prepend_args = { '-i', '4' },
--         },
--       },
--     },
--   },
--
--   -- ---- autocompletion ----------------------------------------------
--   { -- Autocompletion
--     'hrsh7th/nvim-cmp',
--     dependencies = {
--       -- Snippet Engine & its associated nvim-cmp source
--       {
--         'L3MON4D3/LuaSnip',
--         build = (function()
--           -- Build Step is needed for regex support in snippets.
--           -- This step is not supported in many windows environments.
--           -- Remove the below condition to re-enable on windows.
--           if vim.fn.has 'win32' == 1 or vim.fn.executable 'make' == 0 then
--             return
--           end
--           return 'make install_jsregexp'
--         end)(),
--         dependencies = {
--           -- `friendly-snippets` contains a variety of premade snippets.
--           --    See the README about individual language/framework/plugin snippets:
--           --    https://github.com/rafamadriz/friendly-snippets
--           {
--             'rafamadriz/friendly-snippets',
--             config = function()
--               require('luasnip.loaders.from_vscode').lazy_load()
--             end,
--           },
--         },
--       },
--       'saadparwaiz1/cmp_luasnip',
--
--       -- Adds other completion capabilities.
--       --  nvim-cmp does not ship with all sources by default. They are split
--       --  into multiple repos for maintenance purposes.
--       'hrsh7th/cmp-nvim-lsp',
--       'hrsh7th/cmp-buffer',
--       'hrsh7th/cmp-path',
--     },
--     config = function()
--       -- See `:help cmp`
--       local cmp = require 'cmp'
--       local luasnip = require 'luasnip'
--       luasnip.config.setup {}
--
--       local kind_icons = {
--         Text = '󰉿',
--         Method = 'm',
--         Function = '󰊕',
--         Constructor = '',
--         Field = '',
--         Variable = '󰆧',
--         Class = '󰌗',
--         Interface = '',
--         Module = '',
--         Property = '',
--         Unit = '',
--         Value = '󰎠',
--         Enum = '',
--         Keyword = '󰌋',
--         Snippet = '',
--         Color = '󰏘',
--         File = '󰈙',
--         Reference = '',
--         Folder = '󰉋',
--         EnumMember = '',
--         Constant = '󰇽',
--         Struct = '',
--         Event = '',
--         Operator = '󰆕',
--         TypeParameter = '󰊄',
--       }
--       cmp.setup {
--         snippet = {
--           expand = function(args)
--             luasnip.lsp_expand(args.body)
--           end,
--         },
--         completion = { completeopt = 'menu,menuone,noinsert' },
--         -- performance = {
--         --   debounce = 3000,
--         --   throttle = 3000,
--         -- },
--
--         -- For an understanding of why these mappings were
--         -- chosen, you will need to read `:help ins-completion`
--         --
--         -- No, but seriously. Please read `:help ins-completion`, it is really good!
--         mapping = cmp.mapping.preset.insert {
--           -- -- Select the [n]ext item
--           -- ['<C-n>'] = cmp.mapping.select_next_item(),
--           -- -- Select the [p]revious item
--           -- ['<C-p>'] = cmp.mapping.select_prev_item(),
--
--           -- Cycle/select completions with C-j/k/l (mirrors the telescope mappings)
--           -- ['<C-j>'] = cmp.mapping.select_next_item(),
--           -- ['<C-k>'] = cmp.mapping.select_prev_item(),
--
--           -- Scroll the documentation window [b]ack / [f]orward
--           ['<C-b>'] = cmp.mapping.scroll_docs(-4),
--           ['<C-f>'] = cmp.mapping.scroll_docs(4),
--
--           -- Accept ([y]es) the completion.
--           --  This will auto-import if your LSP supports it.
--           --  This will expand snippets if the LSP sent a snippet.
--           ['<C-y>'] = cmp.mapping.confirm { select = true },
--
--           -- If you prefer more traditional completion keymaps,
--           -- you can uncomment the following lines
--           --['<CR>'] = cmp.mapping.confirm { select = true },
--           --['<Tab>'] = cmp.mapping.select_next_item(),
--           --['<S-Tab>'] = cmp.mapping.select_prev_item(),
--
--           -- Manually trigger a completion from nvim-cmp.
--           --  Generally you don't need this, because nvim-cmp will display
--           --  completions whenever it has completion options available.
--           ['<C-Space>'] = cmp.mapping.complete {},
--
--           -- Think of <c-l> as moving to the right of your snippet expansion.
--           --  So if you have a snippet that's like:
--           --  function $name($args)
--           --    $body
--           --  end
--           --
--           -- <c-l> selects the current completion if the menu is open, otherwise
--           -- it moves to the right of each snippet expansion location.
--           -- <c-h> is similar, except moving you backwards through the snippet.
--           ['<C-l>'] = cmp.mapping(function(fallback)
--             if cmp.visible() then
--               cmp.confirm { select = true }
--             elseif luasnip.expand_or_locally_jumpable() then
--               luasnip.expand_or_jump()
--             else
--               fallback()
--             end
--           end, { 'i', 's' }),
--           -- Accept the current completion with Alt-l
--           ['<A-;>'] = cmp.mapping.confirm { select = true },
--           ['<C-h>'] = cmp.mapping(function()
--             if luasnip.locally_jumpable(-1) then
--               luasnip.jump(-1)
--             end
--           end, { 'i', 's' }),
--
--           -- For more advanced Luasnip keymaps (e.g. selecting choice nodes, expansion) see:
--           --    https://github.com/L3MON4D3/LuaSnip?tab=readme-ov-file#keymaps
--           -- Select next/previous item with Tab / Shift + Tab
--           ['<Tab>'] = cmp.mapping(function(fallback)
--             if cmp.visible() then
--               cmp.select_next_item()
--             elseif luasnip.expand_or_locally_jumpable() then
--               luasnip.expand_or_jump()
--             else
--               fallback()
--             end
--           end, { 'i', 's' }),
--           ['<S-Tab>'] = cmp.mapping(function(fallback)
--             if cmp.visible() then
--               cmp.select_prev_item()
--             elseif luasnip.locally_jumpable(-1) then
--               luasnip.jump(-1)
--             else
--               fallback()
--             end
--           end, { 'i', 's' }),
--         },
--         sources = {
--           {
--             name = 'lazydev',
--             -- set group index to 0 to skip loading LuaLS completions as lazydev recommends it
--             group_index = 0,
--           },
--           { name = 'nvim_lsp' },
--           { name = 'luasnip' },
--           { name = 'buffer' },
--           { name = 'path' },
--         },
--         formatting = {
--           fields = { 'kind', 'abbr', 'menu' },
--           format = function(entry, vim_item)
--             vim_item.kind = string.format('%s', kind_icons[vim_item.kind])
--             vim_item.menu = ({
--               nvim_lsp = '[LSP]',
--               luasnip = '[Snippet]',
--               buffer = '[Buffer]',
--               path = '[Path]',
--             })[entry.source.name]
--             return vim_item
--           end,
--         },
--       }
--     end,
--   },
--
--   -- ---- none-ls -----------------------------------------------------
--   {
--     'nvimtools/none-ls.nvim',
--     dependencies = {
--       'nvimtools/none-ls-extras.nvim',
--       'jayp0521/mason-null-ls.nvim', -- ensure dependencies are installed
--     },
--     config = function()
--       local null_ls = require 'null-ls'
--       local formatting = null_ls.builtins.formatting -- to setup formatters
--       local diagnostics = null_ls.builtins.diagnostics -- to setup linters
--
--       -- Formatters & linters for mason to install
--       require('mason-null-ls').setup {
--         ensure_installed = {
--           'prettier', -- ts/js formatter
--           'eslint_d', -- ts/js linter
--           'shfmt', -- Shell formatter
--           'checkmake', -- linter for Makefiles
--           'gofumpt',
--           -- 'stylua', -- lua formatter; Already installed via Mason
--           -- 'ruff', -- Python linter and formatter; Already installed via Mason
--         },
--         automatic_installation = true,
--       }
--
--       local sources = {
--         diagnostics.checkmake,
--         -- formatting.prettier.with {
--         --   filetypes = {
--         --     'html',
--         --     'json',
--         --     'yaml',
--         --     'markdown',
--         --     'javascript',
--         --     'javascriptreact',
--         --     'typescript',
--         --     'typescriptreact',
--         --   },
--         -- },
--         -- formatting.stylua,
--         -- formatting.shfmt.with { args = { '-i', '4' } },
--         -- formatting.terraform_fmt,
--         -- formatting.gofumpt,
--         -- -- require('none-ls.formatting.ruff').with { extra_args = { '--extend-select', 'I' } },
--         -- require 'none-ls.formatting.ruff_format',
--       }
--
--       -- local augroup = vim.api.nvim_create_augroup('LspFormatting', {})
--       null_ls.setup {
--         -- debug = true, -- Enable debug mode. Inspect logs with :NullLsLog.
--         sources = sources,
--         -- Format on save disabled. To re-enable, uncomment the on_attach block below.
--         -- on_attach = function(client, bufnr)
--         --   if client:supports_method 'textDocument/formatting' then
--         --     vim.api.nvim_clear_autocmds { group = augroup, buffer = bufnr }
--         --     vim.api.nvim_create_autocmd('BufWritePre', {
--         --       group = augroup,
--         --       buffer = bufnr,
--         --       callback = function()
--         --         vim.lsp.buf.format { async = false }
--         --       end,
--         --     })
--         --   end
--         -- end,
--       }
--     end,
--   },
--
--   -- ---- gitsigns ----------------------------------------------------
--   -- Adds git related signs to the gutter, as well as utilities for managing changes
--   {
--     'lewis6991/gitsigns.nvim',
--     opts = {
--       signs = {
--         add = { text = '+' },
--         change = { text = '~' },
--         delete = { text = '_' },
--         topdelete = { text = '‾' },
--         changedelete = { text = '~' },
--       },
--       signs_staged = {
--         add = { text = '+' },
--         change = { text = '~' },
--         delete = { text = '_' },
--         topdelete = { text = '‾' },
--         changedelete = { text = '~' },
--       },
--       on_attach = function(bufnr)
--         local gs = require 'gitsigns'
--         vim.keymap.set(
--           'n',
--           '<leader>gb',
--           function() gs.blame_line{ full = true } end,
--           { buffer = bufnr, desc = 'Git blame line' }
--         )
--       end,
--     },
--   },
--
--   -- ---- alpha -------------------------------------------------------
--   {
--     'goolord/alpha-nvim',
--     dependencies = {
--       'nvim-tree/nvim-web-devicons',
--     },
--
--     config = function()
--       local alpha = require 'alpha'
--       local dashboard = require 'alpha.themes.startify'
--
--       dashboard.section.header.val = {
--         [[                                             ]],
--         [[                                             ]],
--         [[                                       ]],
--         [[                                             ]],
--         [[                                             ]],
--         [[                                             ]],
--       }
--
--       alpha.setup(dashboard.opts)
--     end,
--   },
--
--   -- ---- indent-blankline --------------------------------------------
--   {
--     'lukas-reineke/indent-blankline.nvim',
--     main = 'ibl',
--     opts = {
--       indent = {
--         char = '▏',
--       },
--       scope = {
--         show_start = false,
--         show_end = false,
--         show_exact_scope = false,
--       },
--       exclude = {
--         filetypes = {
--           'help',
--           'startify',
--           'dashboard',
--           'packer',
--           'neogitstatus',
--           'NvimTree',
--           'Trouble',
--         },
--       },
--     },
--   },
--
--   -- ---- comment -----------------------------------------------------
--   -- Easily comment visual regions/lines
--   {
--     'numToStr/Comment.nvim',
--     opts = {},
--     config = function()
--       local opts = { noremap = true, silent = true }
--       vim.keymap.set('n', '<C-_>', require('Comment.api').toggle.linewise.current, opts)
--       vim.keymap.set('n', '<C-c>', require('Comment.api').toggle.linewise.current, opts)
--       vim.keymap.set('n', '<C-/>', require('Comment.api').toggle.linewise.current, opts)
--       -- vim.keymap.set(
--       --   'v',
--       --   '<C-_>',
--       --   "<esc><cmd>lua require('Comment.api').toggle.linewise(vim.fn.visualmode())<cr>",
--       --   opts
--       -- )
--       -- vim.keymap.set(
--       --   'v',
--       --   '<C-c>',
--       --   "<esc><cmd>lua require('Comment.api').toggle.linewise(vim.fn.visualmode())<cr>",
--       --   opts
--       -- )
--       vim.keymap.set(
--         'v',
--         '<C-/>',
--         "<esc><cmd>lua require('Comment.api').toggle.linewise(vim.fn.visualmode())<cr>",
--         opts
--       )
--     end,
--   },
--
--   -- ---- metals ------------------------------------------------------
--   {
--     'scalameta/nvim-metals',
--     ft = { 'scala', 'sbt', 'java' },
--     opts = function()
--       local metals_config = require('metals').bare_config()
--
--       metals_config.settings = {
--         showImplicitArguments = true,
--         showImplicitConversionsAndClasses = true,
--         showInferredType = true,
--         superMethodLensesEnabled = true,
--         testUserInterface = 'Test Explorer',
--       }
--
--       -- Pass nvim-cmp capabilities so completion works
--       metals_config.capabilities = require('cmp_nvim_lsp').default_capabilities()
--
--       metals_config.on_attach = function(client, bufnr)
--         require('metals').setup_dap()
--         local metals = require 'metals'
--         vim.keymap.set('n', '<leader>dt', metals.select_test_suite, { desc = 'Metals: Debug test suite', buffer = bufnr })
--         vim.keymap.set('n', '<leader>dc', metals.select_test_case, { desc = 'Metals: Debug test case', buffer = bufnr })
--       end
--
--       return metals_config
--     end,
--     config = function(self, metals_config)
--       local nvim_metals_group =
--         vim.api.nvim_create_augroup('nvim-metals', { clear = true })
--       vim.api.nvim_create_autocmd('FileType', {
--         pattern = self.ft,
--         callback = function()
--           require('metals').initialize_or_attach(metals_config)
--         end,
--         group = nvim_metals_group,
--       })
--     end,
--   },
--
--   -- ---- dap ---------------------------------------------------------
--   -- ┌─────────────┬────────────────────────┐
--   -- │     Key     │         Action         │
--   -- ├─────────────┼────────────────────────┤
--   -- │ F5          │ Continue / start       │
--   -- ├─────────────┼────────────────────────┤
--   -- │ F3          │ Stop                   │
--   -- ├─────────────┼────────────────────────┤
--   -- │ F6          │ Pause                  │
--   -- ├─────────────┼────────────────────────┤
--   -- │ F9          │ Toggle breakpoint      │
--   -- ├─────────────┼────────────────────────┤
--   -- │ F10         │ Step over              │
--   -- ├─────────────┼────────────────────────┤
--   -- │ F11         │ Step into              │
--   -- ├─────────────┼────────────────────────┤
--   -- │ F12         │ Step out               │
--   -- ├─────────────┼────────────────────────┤
--   -- │ <leader>dd  │ Launch / continue      │
--   -- ├─────────────┼────────────────────────┤
--   -- │ <leader>ds  │ Stop                   │
--   -- ├─────────────┼────────────────────────┤
--   -- │ <leader>dx  │ Terminate / reset      │
--   -- ├─────────────┼────────────────────────┤
--   -- │ <leader>db  │ Toggle breakpoint      │
--   -- ├─────────────┼────────────────────────┤
--   -- │ <leader>dB  │ Conditional breakpoint │
--   -- ├─────────────┼────────────────────────┤
--   -- │ <leader>dC  │ Clear all breakpoints  │
--   -- ├─────────────┼────────────────────────┤
--   -- │ <leader>dl  │ List breakpoints       │
--   -- ├─────────────┼────────────────────────┤
--   -- │ <leader>de  │ Evaluate expression    │
--   -- ├─────────────┼────────────────────────┤
--   -- │ <leader>dw  │ Watch word under cursor│
--   -- ├─────────────┼────────────────────────┤
--   -- │ <A-e>       │ Eval with prompt       │
--   -- ├─────────────┼────────────────────────┤
--   -- │ <A-i>       │ Hover eval             │
--   -- ├─────────────┼────────────────────────┤
--   -- │ <leader>du  │ Toggle DAP UI          │
--   -- ├─────────────┼────────────────────────┤
--   -- │ <leader>dr  │ Open REPL              │
--   -- └─────────────┴────────────────────────┘
--   {
--     'mfussenegger/nvim-dap',
--     dependencies = {
--       'nvim-neotest/nvim-nio',
--       'rcarriga/nvim-dap-ui',
--     },
--     config = function()
--       local dap = require 'dap'
--       local dapui = require 'dapui'
--       local colors = colors
--
--       dapui.setup {
--         icons = { expanded = '', collapsed = '', current_frame = '' },
--         controls = {
--           icons = {
--             pause = '',
--             play = '',
--             step_into = '',
--             step_over = '',
--             step_out = '',
--             step_back = '',
--             run_last = '',
--             terminate = '',
--             disconnect = '',
--           },
--         },
--         layouts = {
--           {
--             elements = {
--               { id = 'scopes',      size = 0.50 },
--               -- { id = 'watches',     size = 0.25 },
--               { id = 'breakpoints', size = 0.15 },
--               { id = 'stacks',      size = 0.10 },
--             },
--             position = 'top',
--             size = 12,
--           },
--           {
--             elements = {
--               { id = 'repl', size = 1.0 },
--             },
--             position = 'bottom',
--             size = 10,
--           },
--         },
--       }
--
--       vim.api.nvim_set_hl(0, 'DapBreakpointSign', { fg = colors.redred })
--       vim.fn.sign_define('DapBreakpoint', { text = '●', texthl = 'DapBreakpointSign' })
--       vim.fn.sign_define('DapBreakpointCondition', { text = '', texthl = 'DiagnosticWarn' })
--       vim.api.nvim_set_hl(0, 'DapStoppedLine', { bg = colors.brown })
--       vim.fn.sign_define('DapStopped', { text = '▶', texthl = 'DiagnosticInfo', linehl = 'DapStoppedLine' })
--       vim.fn.sign_define('DapBreakpointRejected', { text = '', texthl = 'DiagnosticHint' })
--
--       -- Open/close dapui automatically when debugging starts/stops
--       dap.listeners.after.event_initialized['dapui_config'] = dapui.open
--       dap.listeners.before.event_terminated['dapui_config'] = dapui.close
--       dap.listeners.before.event_exited['dapui_config'] = dapui.close
--
--       -- Python (debugpy installed via Mason)
--       dap.adapters.python = {
--         type = 'executable',
--         -- venvs use Scripts\python.exe on Windows, bin/python elsewhere
--         command = vim.fn.stdpath 'data'
--           .. (vim.fn.has 'win32' == 1 and '/mason/packages/debugpy/venv/Scripts/python.exe' or '/mason/packages/debugpy/venv/bin/python'),
--         args = { '-m', 'debugpy.adapter' },
--       }
--       dap.adapters.python_remote = {
--         type = 'server',
--         host = '127.0.0.1',
--         port = 5680,
--       }
--       dap.configurations.python = {
--         -- {
--         --   type = 'python',
--         --   request = 'launch',
--         --   name = 'Launch file',
--         --   program = '${file}',
--         --   pythonPath = function()
--         --     local venv = vim.fn.getcwd() .. (vim.fn.has 'win32' == 1 and '/.venv/Scripts/python.exe' or '/.venv/bin/python')
--         --     if vim.fn.executable(venv) == 1 then
--         --       return venv
--         --     end
--         --     return vim.fn.exepath 'python3' or vim.fn.exepath 'python'
--         --   end,
--         -- },
--         {
--           type = 'python_remote',
--           request = 'attach',
--           name = 'Attach to debugpy (5680)',
--           justMyCode = true,
--           pathMappings = {
--             {
--               localRoot = vim.fn.getcwd(),
--               remoteRoot = vim.fn.getcwd(),
--             },
--           },
--         },
--       }
--
--       -- Scala (adapter registered by nvim-metals via setup_dap())
--       dap.configurations.scala = {
--         {
--           type = 'scala',
--           request = 'launch',
--           name = 'Run or Test File',
--           metals = { runType = 'runOrTestFile' },
--         },
--         {
--           type = 'scala',
--           request = 'launch',
--           name = 'Test Target',
--           metals = { runType = 'testTarget' },
--         },
--         {
--           type = 'scala',
--           request = 'attach',
--           name = 'Attach to JVM (port 5005)',
--           hostName = 'localhost',
--           port = 5005,
--           buildTarget = 'root',
--         },
--       }
--
--       -- Keymaps
--       vim.keymap.set('n', '<F5>', dap.continue, { desc = 'DAP: Continue' })
--       vim.keymap.set(
--         'n',
--         '<F9>',
--         dap.toggle_breakpoint,
--         { desc = 'DAP: Toggle breakpoint' }
--       )
--       vim.keymap.set('n', '<F10>', dap.step_over, { desc = 'DAP: Step over' })
--       vim.keymap.set('n', '<F11>', dap.step_into, { desc = 'DAP: Step into' })
--       vim.keymap.set('n', '<F12>', dap.step_out, { desc = 'DAP: Step out' })
--       vim.keymap.set(
--         'n',
--         '<leader>db',
--         dap.toggle_breakpoint,
--         { desc = 'DAP: Toggle breakpoint' }
--       )
--       vim.keymap.set('n', '<leader>dB', function()
--         dap.set_breakpoint(vim.fn.input 'Breakpoint condition: ')
--       end, { desc = 'DAP: Conditional breakpoint' })
--       vim.keymap.set('n', '<leader>de', function()
--         dapui.eval(vim.fn.input 'Evaluate: ')
--       end, { desc = 'DAP: Evaluate with prompt' })
--       vim.keymap.set('n', '<leader>dr', dap.repl.open, { desc = 'DAP: Open REPL' })
--       vim.keymap.set('n', '<leader>du', dapui.toggle, { desc = 'DAP: Toggle UI' })
--       vim.keymap.set('n', '<leader>dx', dap.terminate, { desc = 'DAP: Terminate' })
--     end,
--   },
--
--   -- ---- vimspector --------------------------------------------------
--   { enabled = false, -- was disabled in nvimlua
--     'puremourning/vimspector',
--     init = function()
--       vim.g.vimspector_enable_mappings = 'HUMAN'
--       vim.g.vimspector_sidebar_width = 10
--       vim.g.vimspector_bottombar_height = 5
--     end,
--     config = function()
--       local opts = { noremap = true, silent = true }
--
--       vim.keymap.set('n', '<leader>dd', ':call vimspector#Launch()<CR>', opts)
--       vim.keymap.set('n', '<leader>dc', ':call vimspector#ClearBreakpoints()<CR>', opts)
--       vim.keymap.set('n', '<leader>ds', ':call vimspector#Stop()<CR>', opts)
--       vim.keymap.set('n', '<leader>dl', ':call vimspector#ListBreakpoints()<CR>', opts)
--       vim.keymap.set('n', '<leader>dx', ':VimspectorReset<CR>', opts)
--       vim.keymap.set('n', '<leader>de', ':VimspectorEval', opts)
--       vim.keymap.set('n', '<leader>do', ':VimspectorShowOutput', opts)
--       vim.keymap.set('n', '<A-i>', '<Plug>VimspectorBalloonEval', opts)
--       vim.keymap.set('n', '<A-e>', function()
--         vim.cmd "call vimspector#Evaluate(input('Evaluate: '))"
--       end, opts)
--       vim.keymap.set('n', '<leader>dw', function()
--         local word = vim.fn.expand '<cexpr>'
--         vim.fn['vimspector#AddWatch'](word)
--       end, opts)
--     end,
--   },
--
--   -- ---- misc --------------------------------------------------------
--   -- Standalone plugins with less than 10 lines of config go here
--   {
--     { 'tpope/vim-surround' },
--     -- file system cmds
--     { 'tpope/vim-eunuch' },
--     -- Detect tabstop and shiftwidth automatically
--     { 'tpope/vim-sleuth' },
--     -- {
--     --   -- Tmux & split window navigation
--     --   'christoomey/vim-tmux-navigator',
--     -- },
--     -- {
--     --   -- Powerful Git integration for Vim
--     --   'tpope/vim-fugitive',
--     -- },
--     -- {
--     --   -- GitHub integration for vim-fugitive
--     --   'tpope/vim-rhubarb',
--     -- },
--     {
--       -- Hints keybinds
--       'folke/which-key.nvim',
--       opts = {
--         delay = 1000, -- ms before popup appears
--       },
--     },
--     {
--       -- Autoclose parentheses, brackets, quotes, etc.
--       'windwp/nvim-autopairs',
--       event = 'InsertEnter',
--       config = true,
--       opts = {},
--     },
--     -- TODO colorizer not working?
--     {
--       -- Highlight todo, notes, etc in comments
--       'folke/todo-comments.nvim',
--       event = 'VimEnter',
--       dependencies = { 'nvim-lua/plenary.nvim' },
--       opts = { signs = false },
--     },
--     -- results in this error on boot
--     -- vim.tbl_flatten is deprecated. Run ":checkhealth vim.deprecated" for more information
--     -- {
--     --   -- High-performance color highlighter
--     --   'norcalli/nvim-colorizer.lua',
--     --   config = function()
--     --     require('colorizer').setup()
--     --   end,
--     -- },
--     {
--       'szw/vim-maximizer',
--       keys = {
--         { '<leader>M', '<cmd>MaximizerToggle<CR>', desc = 'Toggle maximize window' },
--       },
--     },
--     {
--       'majutsushi/tagbar',
--       keys = {
--         { '<A-3>', '<cmd>TagbarToggle<CR>', desc = 'Toggle Tagbar' },
--       },
--       init = function()
--         vim.g.tagbar_show_linenumbers = 1
--         vim.g.tagbar_compact = 1
--         vim.g.tagbar_foldlevel = 0
--       end,
--     },
--   },
-- }, {
--   install = { missing = true },
-- })

-- The line beneath this is called `modeline`. See `:help modeline`
-- vim: ts=2 sts=2 sw=2 et
