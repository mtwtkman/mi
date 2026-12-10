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
assert(vim.o.complete:find("F", 1, true))
assert(vim.o.completeopt:find("popup", 1, true))
dofile("packages/neovim/tests/completion.lua")
print("Full startup smoke test passed")
