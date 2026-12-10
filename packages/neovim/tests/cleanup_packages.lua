local plugins = require("plugins")
assert(vim.fn.exists(":CleanupPackages") == 2)
local function plugin(name, active)
  return { spec = { name = name }, active = active }
end
local removable, active = plugins.cleanup_candidates({
  plugin("gitsigns.nvim", true),
  plugin("diffview-plus.nvim", false),
  plugin("neogit", true),
  plugin("gitlinker.nvim", true),
  plugin("haskell-tools.nvim", false),
  plugin("plenary.nvim", false),
  plugin("cmp-cmdline", false),
  plugin("nvim-cmp", true),
})
assert(vim.deep_equal(removable, { "cmp-cmdline", "plenary.nvim" }))
assert(vim.deep_equal(active, { "nvim-cmp" }))
-- Verify the real command's selection and deletion arguments without touching disk.
local get, del, confirm = vim.pack.get, vim.pack.del, vim.fn.confirm
local calls = {}
vim.pack.get = function(names, opts)
  assert(names == nil and opts.info == false)
  return { plugin("haskell-tools.nvim", false), plugin("plenary.nvim", false) }
end
vim.pack.del = function(names) calls[#calls + 1] = names end
local ok, err = pcall(function()
  vim.fn.confirm = function() return 2 end
  vim.cmd("CleanupPackages")
  assert(#calls == 0)
  vim.cmd("CleanupPackages!")
  assert(vim.deep_equal(calls, { { "plenary.nvim" } }))
end)
vim.pack.get, vim.pack.del, vim.fn.confirm = get, del, confirm
assert(ok, err)
print("Package cleanup regression tests passed")
