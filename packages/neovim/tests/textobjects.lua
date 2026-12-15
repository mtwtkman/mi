-- Exercise the real plugin, bundled Lua parser and upstream textobjects query.
assert(not pcall(require, "nvim-treesitter"), "Parser manager must not be installed")
for _, key in ipairs({ "af", "if", "ac", "ic", "aa", "ia", "al", "il" }) do
  for _, mode in ipairs({ "x", "o" }) do
    assert(vim.fn.maparg(key, mode) ~= "", "Missing text object: " .. key)
  end
end
local api = vim.api
local previous = api.nvim_get_current_buf()
local buf = api.nvim_create_buf(false, false)
api.nvim_set_current_buf(buf)
api.nvim_buf_set_lines(buf, 0, -1, false, { "local function foo(x)", "  return x + 1", "end" })
vim.bo[buf].filetype = "lua"
assert(vim.treesitter.get_parser(buf))
assert(vim.treesitter.query.get("lua", "textobjects"))
assert(not vim.treesitter.highlighter.active[buf], "Tree-sitter highlighting is active")
api.nvim_win_set_cursor(0, { 2, 9 })
api.nvim_feedkeys("yaf", "mx", false)
local outer = vim.fn.getreg('"')
assert(outer:find("function foo", 1, true) and outer:find("end", 1, true), outer)
api.nvim_win_set_cursor(0, { 2, 9 })
api.nvim_feedkeys("yif", "mx", false)
assert(vim.trim(vim.fn.getreg('"')) == "return x + 1", vim.fn.getreg('"'))
assert(not vim.treesitter.highlighter.active[buf], "Text objects enabled highlighting")

-- A missing parser must not turn an operator into an unrelated edit.
vim.bo[buf].filetype = "mi_no_parser"
api.nvim_buf_set_lines(buf, 0, -1, false, { "unchanged" })
api.nvim_win_set_cursor(0, { 1, 0 })
api.nvim_feedkeys("daf", "mx", false)
assert(api.nvim_get_current_line() == "unchanged")
api.nvim_set_current_buf(previous)
api.nvim_buf_delete(buf, { force = true })
print("Tree-sitter text object tests passed")
