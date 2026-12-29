local g = vim.g
local map = vim.keymap.set
local o = vim.o
local opt = vim.opt

-- leader
g.mapleader = ","
g.mapleaderlocal = "'"

-- system interactions
opt.clipboard = { "unnamed", "unnamedplus", }
o.swapfile = false
o.timeoutlen = 400
o.undofile = true
o.updatetime = 300

-- appearance
o.colorcolumn = "+1"
o.cursorline = true
opt.fillchars = { eob = " " } -- disable tildes below last line in buffer
o.ignorecase = true
o.list = true
o.number = true
o.termguicolors = true

-- editing
o.breakindent = true
o.expandtab = true
o.foldcolumn = "0"
o.foldenable = true
o.foldexpr = "v:lua.vim.treesitter.foldexpr()"
o.foldlevel = 99
o.foldlevelstart = 99
o.foldmethod = "expr"
o.foldtext = ""
o.shiftround = true
o.shiftwidth = 4
o.tabstop = 4
o.smartindent = true
o.splitbelow = true
o.splitright = true

-- shortcuts for window navigation
map("n", "<C-h>", "<C-w>h")
map("n", "<C-j>", "<C-w>j")
map("n", "<C-k>", "<C-w>k")
map("n", "<C-l>", "<C-w>l")

-- move visual blocks around with J/K/up/down
map("v", "<Down>", ":m '>+1<CR>gv=gv")
map("v", "<Up>", ":m '<-2<CR>gv=gv")
map("v", "J", ":m '>+1<CR>gv=gv")
map("v", "K", ":m '<-2<CR>gv=gv")

-- keep search terms centered
map("n", "n", "nzzzv")
map("n", "N", "Nzzzv")


-- display diagnostics
vim.diagnostic.config({
  virtual_lines    = { severity = { min = vim.diagnostic.severity.ERROR, }, },
  virtual_text     = { severity = { min = vim.diagnostic.severity.INFO, max = vim.diagnostic.severity.WARN, }, },
  severity_sort    = true,
  update_in_insert = false,
})

-- load plugins et al
require("plugins")
require("autocmds")
