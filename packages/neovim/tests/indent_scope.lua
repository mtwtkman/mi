-- Run independently of external plugins. Exercise the same functions and
-- mappings as the real startup (stub only unrelated keymap dependencies).
for _, name in ipairs({ "neogit", "local_plugins.finder" }) do
  package.loaded[name] = setmetatable({}, { __index = function() return function() end end })
end
require("core.keymaps")
assert(package.loaded["local_plugins.indent_scope"] == nil, "Indent scope must be lazy")
local api = vim.api
local scope = require("local_plugins.indent_scope")
local function keys(s)
  api.nvim_feedkeys(api.nvim_replace_termcodes(s, true, false, true), "mx", false)
end
local function set(lines, row)
  api.nvim_buf_set_lines(0, 0, -1, false, lines)
  api.nvim_win_set_cursor(0, { row, 0 })
end
local function check(row, count, expected)
  local got = scope.scope(row, count)
  assert(vim.deep_equal(got, expected), vim.inspect(got))
end
local source = {
  "def main():", "  if enabled:", "    run()", "", "    if nested:",
  "      validate()", "    save()", "  cleanup()", "done()",
}
set(source, 3)
check(3, 1, { first = 3, last = 7, before = 2, after = 8 })
check(4, 1, { first = 3, last = 7, before = 2, after = 8 })
check(6, 2, { first = 3, last = 7, before = 2, after = 8 })
check(3, 2, { first = 2, last = 8, before = 1, after = 9 })
check(3, 3, nil)
check(1, 1, nil)

keys("vii")
assert(api.nvim_get_mode().mode == "V", api.nvim_get_mode().mode)
assert(vim.fn.line("v") == 3 and vim.fn.line(".") == 7)
keys("<Esc>")
api.nvim_win_set_cursor(0, { 3, 0 })
keys("yai")
assert(vim.fn.getregtype() == "V")
assert(vim.deep_equal(vim.fn.getreg('"', 1, true), { unpack(source, 2, 8) }))
api.nvim_win_set_cursor(0, { 3, 0 })
keys("y2ii")
assert(vim.deep_equal(vim.fn.getreg('"', 1, true), { unpack(source, 2, 8) }))
api.nvim_win_set_cursor(0, { 3, 0 })
keys("[i")
assert(api.nvim_win_get_cursor(0)[1] == 2)
api.nvim_win_set_cursor(0, { 3, 0 })
keys("]i")
assert(api.nvim_win_get_cursor(0)[1] == 8)
api.nvim_win_set_cursor(0, { 3, 0 })
keys("dii")
assert(vim.deep_equal(api.nvim_buf_get_lines(0, 0, -1, false),
  { source[1], source[2], source[8], source[9] }))
api.nvim_win_set_cursor(0, { 1, 0 })
keys("dii")
assert(vim.deep_equal(api.nvim_buf_get_lines(0, 0, -1, false),
  { source[1], source[2], source[8], source[9] }))

vim.bo.tabstop = 4
set({ "", "\tfoo", "", "    bar", "  lower", "" }, 2)
check(1, 1, { first = 2, last = 4, after = 5 })
check(3, 1, { first = 2, last = 4, after = 5 })
set({ "  foo", "", "  bar", "" }, 3)
check(3, 1, { first = 1, last = 3 })
check(4, 1, { first = 1, last = 3 })
set({ "", "  ", "" }, 2)
check(2, 1, nil)
print("Indent scope regression tests passed")
