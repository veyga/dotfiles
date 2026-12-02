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
