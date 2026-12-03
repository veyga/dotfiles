"********************************************************
"**************   GENERAL SETTINGS **********************
"********************************************************
set number relativenumber
set hidden
set autoread
" set clipboard+=unnamedplus
set clipboard=unnamed
"unnamed  = one line deletes/yanks will cycle through registers
"set termguicolors
set splitright
set nohlsearch
set splitbelow
set expandtab
set autoindent
set tabstop=2
set softtabstop=2
set shiftwidth=2
set ignorecase
set smartcase
set nobackup
" Always write LF (unix) line endings, even on Windows, so files stay
" portable between Windows and mac. Reading still detects CRLF files;
" they get converted to LF on save. Batch files keep CRLF.
set fileformats=unix,dos
augroup force_unix_eol
  autocmd!
  autocmd BufWritePre * if &modifiable && &filetype !~# '^\(dosbatch\)$' | setlocal fileformat=unix | endif
augroup END
" Cursor shape: block in normal/visual, bar in insert, underline in replace.
" (The PowerShell prompt leaves a bar cursor, so vim must set it explicitly.)
if has('win32') && &term ==# 'win32'
  " Windows console vim ignores t_SI/t_EI; send the escape codes directly
  " and turn off its own legacy cursor sizing, which fights with them.
  set guicursor=
  augroup cursor_shape
    autocmd!
    autocmd VimEnter,InsertLeave * call echoraw("\e[2 q")
    autocmd InsertEnter * call echoraw(v:insertmode ==# 'r' ? "\e[4 q" : "\e[6 q")
    " back to a bar for the PowerShell prompt (vi insert mode)
    autocmd VimLeave * call echoraw("\e[6 q")
  augroup END
else
  let &t_SI = "\e[6 q"
  let &t_SR = "\e[4 q"
  let &t_EI = "\e[2 q"
endif
" Backspace deletes over indentation, line breaks, and text typed before
" entering insert mode (defaults.vim normally sets this, but a custom vimrc
" skips defaults.vim).
set backspace=indent,eol,start
" Some terminals (e.g. Alacritty on Windows) send DEL (0x7f, shown as ^?) for
" Backspace, which Windows console vim inserts literally; treat it as <BS>.
if has('win32')
  inoremap <Char-127> <BS>
  cnoremap <Char-127> <BS>
endif
set mouse=nv
" set colorcolumn=100
" set textwidth=100
set nowrap
set noswapfile
set autochdir
set nohlsearch
set noswapfile
syntax on
colorscheme elflord
