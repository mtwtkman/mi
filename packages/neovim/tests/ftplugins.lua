-- Exercise the actual Quickfix FileType loader, not just init.lua.
vim.cmd("enew")
local source = vim.api.nvim_get_current_buf()
vim.fn.setqflist({ { bufnr = source, lnum = 1, col = 1, text = "test" } })
vim.cmd("copen")
assert(vim.bo.filetype == "qf")
assert(vim.v.errmsg == "", vim.v.errmsg)
for _, lhs in ipairs({ "q", "<CR>", "s", "v", "t", "o" }) do
  local mapping = vim.fn.maparg(lhs, "n", false, true)
  assert(mapping.buffer == 1, "Missing Quickfix local mapping: " .. lhs)
end
vim.cmd("cclose")

-- Exercise each remaining custom ftplugin in a scratch buffer.
for _, ft in ipairs({ "DiffviewFiles", "help", "lsplog", "nvim-pack" }) do
  vim.cmd("enew")
  vim.cmd("runtime after/ftplugin/" .. ft .. ".lua")
  local mapping = vim.fn.maparg("q", "n", false, true)
  assert(mapping.buffer == 1, "Missing local q mapping: " .. ft)
  vim.cmd("bwipeout!")
end
print("Filetype plugin regression tests passed")
