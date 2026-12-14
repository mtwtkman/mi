-- Run after the real init.lua in a clean CI environment.
assert(vim.v.errmsg == "", vim.v.errmsg)
assert(vim.g.colors_name == "mi")
assert(vim.o.wildmenu)
assert(vim.o.wildmode == "noselect:lastused,full")
assert(vim.o.wildoptions == "pum")
assert(#vim.api.nvim_get_autocmds({ group = "MiCmdlineCompletion", event = "CmdlineChanged" }) > 0)
for _, name in ipairs({ "gitsigns", "diffview", "neogit", "gitlinker" }) do
  assert(pcall(require, name), "Failed to load " .. name)
end
assert(not pcall(require, "plenary"), "Plenary must not be installed in clean CI")
assert(not pcall(require, "cmp_cmdline"), "cmp-cmdline must not be installed in clean CI")
for _, name in ipairs({ "cmp", "cmp_nvim_lsp", "cmp_buffer", "cmp_path" }) do
  assert(not pcall(require, name), name .. " must not be installed in clean CI")
end
assert(vim.o.autocomplete)
assert(vim.o.pumborder == "single")
assert(vim.api.nvim_get_hl(0, { name = "PmenuBorder", link = false }).fg == 0xffffff)
assert(vim.o.complete:find("F", 1, true))
assert(vim.o.completeopt:find("popup", 1, true))
dofile("packages/neovim/tests/completion.lua")
assert(vim.fn.exists(":DiffviewOpen") == 2)
assert(vim.fn.exists(":DiffviewClose") == 2)
assert(vim.fn.exists(":DiffviewFileHistory") == 2)
local packages = vim.pack.get()
local found = false
for _, p in ipairs(packages) do
  assert(p.spec.name ~= "diffview.nvim", "Legacy Diffview installed in clean CI")
  if p.spec.name == "diffview-plus.nvim" then
    found = p.active and p.spec.src == "https://github.com/dlyongemallo/diffview-plus.nvim"
  end
end
assert(found, "Diffview-plus must be active")
assert(require("neogit.config").values.integrations.diffview ~= false)
dofile("packages/neovim/tests/ftplugins.lua")
-- All declared packages must be active before native :packdel ++all is safe.
local declared = {
  ["gitsigns.nvim"] = true, ["diffview-plus.nvim"] = true,
  ["neogit"] = true, ["gitlinker.nvim"] = true, ["haskell-tools.nvim"] = true,
}
for _, plugin in ipairs(vim.pack.get(nil, { info = false })) do
  if declared[plugin.spec.name] then
    assert(plugin.active, "Inactive declared package: " .. plugin.spec.name)
    declared[plugin.spec.name] = nil
  end
end
assert(next(declared) == nil, "Missing declared package")
assert(vim.fn.exists(":CleanupPackages") == 0)
assert(vim.fn.exists(":packdel") == 2)
assert(type(vim.g.haskell_tools.hls.on_attach) == "function")
assert(package.loaded["haskell-tools"] == nil, "Haskell tooling initialized before opening a Haskell file")
dofile("packages/neovim/tests/finder.lua")
dofile("packages/neovim/tests/dir_manager.lua")
-- Native mappings must remain available after applying mi's LSP attach hook.
local buf = vim.api.nvim_get_current_buf()
require("lsp.config").make_default().on_attach({
  supports_method = function() return false end,
}, buf)
for _, key in ipairs({ "grr", "gri", "grn", "gra", "grt", "gx" }) do
  assert(vim.fn.maparg(key, "n") ~= "", "Missing native mapping: " .. key)
end
for _, key in ipairs({ "gr", "gi", "<space>D", "<space>rn", "<space>ca", "g<C-k>" }) do
  assert(vim.fn.maparg(key, "n", false, true).buffer ~= 1, "Obsolete buffer mapping: " .. key)
end
assert(vim.fn.maparg("<C-s>", "i") ~= "", "Missing native signature help mapping")
-- Ctrl+] must exit editing modes without overriding Normal-mode tag navigation.
for _, mode in ipairs({ "i", "x", "s" }) do
  assert(vim.fn.maparg("<C-]>", mode):lower() == "<esc>", "Missing Ctrl+] escape mapping in " .. mode)
end
assert(vim.fn.maparg("<C-]>", "n") == "", "Ctrl+] must retain native Normal-mode behavior")
print("Full startup smoke test passed")
