vim.g.mapleader = ","

-- Use native file watching for external edits (including AI agents).
vim.o.autoread = true
vim.opt.hidden = true
vim.opt.undofile = true
vim.opt.encoding = "UTF-8"
vim.opt.shiftwidth = 2
vim.opt.smartindent = true
vim.opt.smarttab = true
vim.opt.showmatch = true
vim.o.whichwrap = "b,s,h,l,<,>,[,]"
vim.opt.backup = false
vim.opt.writebackup = false
vim.opt.swapfile = false
vim.opt.history = 1000
vim.opt.incsearch = true
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.foldmethod = "marker"
vim.opt.mouse = ""
vim.opt.clipboard = "unnamedplus"
vim.opt.splitbelow = true
vim.opt.splitright = true
vim.opt.updatetime = 300
vim.cmd("set shortmess+=c")
vim.o.backspace = "indent,eol,start"
vim.o.switchbuf = "useopen,uselast"

vim.cmd.syntax("enable")
vim.cmd.filetype({ "plugin", "indent", "on" })
vim.opt.termguicolors = true
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.cursorline = true
vim.opt.ruler = true
vim.opt.title = true
vim.opt.showtabline = 2
vim.opt.tabstop = 2
vim.opt.expandtab = true
vim.opt.cmdheight = 2
vim.opt.wrap = false
vim.opt.scrolloff = 5
vim.opt.signcolumn = "yes"
vim.o.statusline = "%!v:lua.require('core.statusline').render()"
vim.o.completeopt = "menu,menuone,noselect"
if vim.fn.executable("rg") == 1 then
  vim.o.grepprg = "rg --vimgrep --smart-case --hidden"
  vim.o.grepformat = "%f:%l:%c:%m"
end
