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
local terminal = require("core.terminal")
-- Exercise the same buffer-local mappings installed by TermOpen.
local terminal_test_buf = vim.api.nvim_create_buf(false, true)
vim.api.nvim_buf_call(terminal_test_buf, function()
  terminal.set_terminal_keymaps()
  for _, key in ipairs({ "<Esc>", "<C-[>" }) do
    local map = vim.fn.maparg(key, "t", false, true)
    assert(map.buffer == 1, "Missing buffer-local terminal mapping: " .. key)
    assert(map.rhs:lower() == [[<c-\><c-n>]], "Incorrect terminal escape mapping: " .. key)
  end
end)
vim.api.nvim_buf_delete(terminal_test_buf, { force = true })
require("core.autocmds")
require("core.commands")
for _, name in ipairs({
  "UpdatePackage", "RelativeNumberToggle", "ReloadInitLua",
  "ReloadCurrentLuaFile", "FocusFile", "LspInfo", "CleanupPackages",
}) do
  assert(vim.fn.exists(":" .. name) == 0, "Obsolete command: " .. name)
end
for _, name in ipairs({ "RenameFile", "CreateNewFile" }) do
  assert(vim.fn.exists(":" .. name) == 2, "Missing command: " .. name)
end
-- Verify the defaults we rely on, even in the minimal CI startup.
assert(vim.o.hidden and vim.o.smarttab and vim.o.incsearch and vim.o.ruler)
assert(not vim.o.backup)
assert(vim.o.encoding:lower() == "utf-8")
assert(vim.o.backspace == "indent,eol,start")
assert(vim.o.history == 1000)
local lsp = require("lsp.config").make_default()
assert(type(lsp.on_attach) == "function")
assert(lsp.flags == nil and lsp.capabilities == nil)
assert(vim.diagnostic.config().float.border == "rounded")
assert(vim.diagnostic.config().signs.text[vim.diagnostic.severity.ERROR] ~= nil)
print("Neovim core smoke test passed")

-- Tree collection is lazy, deterministic, and never traverses symlink directories.
local tree = require("local_plugins.dir_manager.tree")
local manager = require("local_plugins.dir_manager")
local root = vim.fn.tempname()
vim.fn.mkdir(root .. "/a/b", "p")
vim.fn.writefile({}, root .. "/a/b/file")
vim.fn.writefile({}, root .. "/z")
local ok, err = pcall(function()
  local entries = tree.collect(root, {})
  assert(#entries == 2 and entries[1].path == "a")
  entries = tree.collect(root, { a = true, ["a/b"] = true })
  assert(#entries == 4 and entries[3].path == "a/b/file")
  assert(manager.entry(root, "a/b/file") == root .. "/a/b/file")
  assert(manager.entry(root, "a/../z") == nil)
  assert(manager.entry(root, "/z") == nil)
  assert(manager.entry(root, "a//b") == nil)
end)
vim.fn.delete(root, "rf")
assert(ok, err)
