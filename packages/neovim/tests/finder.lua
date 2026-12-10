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
local special = "./a:12:34:\tfile.lua"
local record = vim.base64.encode(special) .. "\t7\t3\ttext:with:colons"
local structured = parser.structured_grep(record)
assert(structured.filename == special and structured.lnum == 7 and structured.col == 3)
assert(parser.structured_grep("invalid") == nil)

-- Exercise startup failure, cancellation and repeat invocation without fzf.
local saved_start, saved_stop, saved_notify = vim.fn.jobstart, vim.fn.jobstop, vim.notify
local exit, stopped, launched
local before = #vim.api.nvim_list_wins()
local success, failure = pcall(function()
  vim.notify = function() end
  vim.fn.jobstart = function() return -1 end
  fzf.run({ source = { "true" }, cwd = original_cwd }, function() error("unexpected selection") end)
  assert(#vim.api.nvim_list_wins() == before)
  vim.fn.jobstart = function(_, opts)
    launched = (launched or 0) + 1
    exit = opts.on_exit
    return 123
  end
  vim.fn.jobstop = function(id) stopped = id end
  local opts = { source = { "true" }, cwd = original_cwd }
  local callback = function() error("unexpected selection") end
  fzf.run(opts, callback)
  fzf.run(opts, callback)
  assert(launched == 1)
  exit(123, 130)
  assert(vim.wait(1000, function() return #vim.api.nvim_list_wins() == before end))
  fzf.run(opts, callback)
  assert(launched == 2)
  vim.api.nvim_win_close(vim.api.nvim_get_current_win(), true)
  assert(vim.wait(1000, function() return stopped == 123 end))
end)
vim.fn.jobstart, vim.fn.jobstop, vim.notify = saved_start, saved_stop, saved_notify
assert(success, failure)
print("Finder regression tests passed")
