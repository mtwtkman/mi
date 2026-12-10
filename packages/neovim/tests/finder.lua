local parser = require("local_plugins.quickfix.parser")
assert(parser.file("a:12:34:b").filename == "a:12:34:b")
local grep = parser.grep("./a:b.lua:10:25:hello:world")
assert(grep.filename == "./a:b.lua" and grep.lnum == 10 and grep.col == 25)
assert(grep.text == "hello:world")
assert(parser.grep("invalid") == nil)
assert(parser.buffer("12\tterm://bash").bufnr == 12)
assert(parser.buffer_local("8:unsaved", 42).bufnr == 42)

local fzf = require("local_plugins.quickfix.fzf")
local processor = require("local_plugins.quickfix.processor")
local original_run = fzf.run
local original_cwd = vim.fn.getcwd()
local root = vim.fn.tempname()
vim.fn.mkdir(root, "p")
local ok, err = pcall(function()
  vim.cmd("lcd " .. vim.fn.fnameescape(root))
  fzf.run = function(opts, callback)
    assert(opts.cwd == root)
    vim.cmd("lcd " .. vim.fn.fnameescape(original_cwd))
    callback({ "a:12:34:b" })
  end
  processor.run({ title = "Files", parser = parser.file })
  local item = vim.fn.getqflist()[1]
  assert(vim.api.nvim_buf_get_name(item.bufnr) == root .. "/a:12:34:b")
end)
fzf.run = original_run
vim.cmd("cclose")
vim.cmd("lcd " .. vim.fn.fnameescape(original_cwd))
vim.fn.delete(root, "rf")
assert(ok, err)
print("Finder regression tests passed")


local structured = parser.structured_grep("613a31323a33343a62\t7\t9\tdisplay")
assert(structured.filename == "a:12:34:b")
assert(structured.lnum == 7 and structured.col == 9)
assert(parser.structured_grep("bad") == nil)
assert(parser.structured_grep("abc\t1\t1\tbad") == nil)

-- A prepare failure must leave no window, workspace or active session behind.
local windows = #vim.api.nvim_list_wins()
local workspace
for _ = 1, 2 do
  fzf.run({
    cwd = vim.fn.getcwd(),
    lines = {},
    prepare = function(dir)
      workspace = dir
      error("intentional preparation failure")
    end,
  }, function() error("failed finder must not call back") end)
  assert(workspace and vim.fn.isdirectory(workspace) == 0)
  assert(#vim.api.nvim_list_wins() == windows)
  workspace = nil
end
