if vim.loader then
  vim.loader.enable()
end
require("core.options")
vim.cmd.colorscheme("mi")
require("plugins")
require("core.terminal")
require("core.commands")
require("core.autocmds")
require("core.keymaps")
require("lsp")
