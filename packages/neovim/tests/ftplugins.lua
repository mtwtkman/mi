-- Exercise the actual Quickfix FileType loader, not just init.lua.
vim.cmd("enew")
local source = vim.api.nvim_get_current_buf()
vim.fn.setqflist({ { bufnr = source, lnum = 1, col = 1, text = "test" } })
vim.cmd("copen")
assert(vim.bo.filetype == "qf")
assert(vim.v.errmsg == "", vim.v.errmsg)
for _, lhs in ipairs({ "q", "<CR>", "s", "v", "t", "o", "]q", "[q" }) do
  local mapping = vim.fn.maparg(lhs, "n", false, true)
  assert(mapping.buffer == 1, "Missing Quickfix local mapping: " .. lhs)
end
vim.cmd("cclose")

-- The same filetype is used for LSP document symbols (location lists).
vim.api.nvim_buf_set_lines(source, 0, -1, false, { "one", "two", "three" })
vim.bo.modified = false
local items = {
  { bufnr = source, lnum = 2, col = 1, text = "first" },
  { bufnr = source, lnum = 3, col = 1, text = "second" },
}
local function press(keys)
  vim.api.nvim_feedkeys(vim.keycode(keys), "mx", false)
end

vim.fn.setloclist(0, {}, " ", { items = items })
vim.cmd("lopen")
assert(vim.bo.filetype == "qf")
for _, lhs in ipairs({ "q", "<CR>", "s", "v", "t", "o", "]q", "[q" }) do
  local mapping = vim.fn.maparg(lhs, "n", false, true)
  assert(mapping.buffer == 1, "Missing Location list local mapping: " .. lhs)
end
press("]q")
assert(vim.api.nvim_get_current_buf() == source)
assert(vim.fn.line(".") == 3, "Location list next mapping")
vim.cmd("lopen")
press("[q")
assert(vim.api.nvim_get_current_buf() == source)
assert(vim.fn.line(".") == 2, "Location list previous mapping")
vim.cmd("lopen")
vim.api.nvim_win_set_cursor(0, { 2, 0 })
press("<CR>")
assert(vim.api.nvim_get_current_buf() == source)
assert(vim.fn.line(".") == 3, "Location list selected entry")
assert(vim.fn.getloclist(0, { winid = 0 }).winid == 0)

for _, lhs in ipairs({ "s", "v", "t" }) do
  vim.cmd("lopen")
  vim.api.nvim_win_set_cursor(0, { 1, 0 })
  press(lhs)
  assert(vim.api.nvim_get_current_buf() == source, "Location list open: " .. lhs)
  assert(vim.fn.line(".") == 2, "Location list selected entry: " .. lhs)
  if lhs == "t" then
    assert(#vim.api.nvim_list_tabpages() == 2)
    vim.cmd("tabonly")
  else
    assert(#vim.api.nvim_tabpage_list_wins(0) == 2)
    vim.cmd("only")
  end
end
vim.cmd("lopen")
press("q")
assert(vim.fn.getloclist(0, { winid = 0 }).winid == 0, "Location list close")

-- Exercise each remaining custom ftplugin in a scratch buffer.
for _, ft in ipairs({ "DiffviewFiles", "help", "lsplog", "nvim-pack" }) do
  vim.cmd("enew")
  vim.cmd("runtime after/ftplugin/" .. ft .. ".lua")
  local mapping = vim.fn.maparg("q", "n", false, true)
  assert(mapping.buffer == 1, "Missing local q mapping: " .. ft)
  vim.cmd("bwipeout!")
end
print("Filetype plugin regression tests passed")
