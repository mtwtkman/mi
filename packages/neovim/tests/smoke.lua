-- Test core settings independently of third-party plugins and network access.
assert(vim.fn.has("nvim-0.13") == 1)
require("core.options")
vim.cmd.colorscheme("mi")
assert(vim.g.colors_name == "mi")
assert(vim.o.termguicolors)
assert(vim.o.background == "dark")
assert(vim.api.nvim_get_hl(0, { name = "Normal", link = false }).bg == 0x000000)
assert(vim.api.nvim_get_hl(0, { name = "Normal", link = false }).fg == 0xffffff)
assert(vim.o.completeopt:find("noselect", 1, true))
require("core.terminal")
require("core.autocmds")
require("core.commands")
for _, name in ipairs({
  "UpdatePackage", "RelativeNumberToggle", "ReloadInitLua",
  "ReloadCurrentLuaFile", "FocusFile", "LspInfo",
}) do
  assert(vim.fn.exists(":" .. name) == 0, "Obsolete command: " .. name)
end
for _, name in ipairs({ "RenameFile", "CreateNewFile", "CleanupPackages" }) do
  assert(vim.fn.exists(":" .. name) == 2, "Missing command: " .. name)
end
print("Neovim core smoke test passed")
