-- Public entry points must not load implementation modules until called.
local finder_module = "local_plugins.finder.app.finder"
assert(package.loaded[finder_module] == nil)
local finder = require("local_plugins.finder")
assert(package.loaded[finder_module] == nil)
local saved_preload = package.preload[finder_module]
local calls = {}
package.preload[finder_module] = function()
  local stub = {}
  for _, name in ipairs({ "find_files", "find_recent_buffers", "buffer_search", "live_grep" }) do
    stub[name] = function(...)
      calls[#calls + 1] = { name, ... }
      return name
    end
  end
  return stub
end
for _, name in ipairs({ "find_files", "find_recent_buffers", "buffer_search", "live_grep" }) do
  assert(finder[name]("query") == name)
  assert(vim.deep_equal(calls[#calls], { name, "query" }))
end
package.loaded[finder_module] = nil
package.preload[finder_module] = saved_preload

local parser = require("local_plugins.finder.parser")
assert(parser.file("a:12:34:b").filename == "a:12:34:b")
local grep = parser.grep("./a:b.lua:10:25:hello:world")
assert(grep.filename == "./a:b.lua" and grep.lnum == 10 and grep.col == 25)
assert(grep.text == "hello:world")
assert(parser.grep("invalid") == nil)
assert(parser.buffer("12\tterm://bash").bufnr == 12)
assert(parser.buffer_local("8:unsaved", 42).bufnr == 42)

local fzf = require("local_plugins.finder.fzf")
local processor = require("local_plugins.finder.processor")
local original_run = fzf.run
local original_cwd = vim.fn.getcwd()
local root = vim.fn.tempname()
vim.fn.mkdir(root, "p")
local ok, err = pcall(function()
  vim.cmd("lcd " .. vim.fn.fnameescape(root))
  fzf.run = function(opts, callback)
    assert(opts.cwd == root)
    vim.cmd("lcd " .. vim.fn.fnameescape(original_cwd))
    callback({ "a:12:34:b" }, "ctrl-q")
  end
  processor.run({ title = "Files", parser = parser.file })
  local item = vim.fn.getqflist()[1]
  assert(vim.api.nvim_buf_get_name(item.bufnr) == root .. "/a:12:34:b")
  vim.cmd("cclose")
  vim.cmd("lcd " .. vim.fn.fnameescape(root))
  local previous = vim.fn.getqflist()
  local origin = vim.api.nvim_get_current_win()
  fzf.run = function(opts, callback)
    assert(opts.cwd == root)
    vim.cmd("lcd " .. vim.fn.fnameescape(original_cwd))
    callback({ "a:12:34:b", "second file" }, "")
  end
  processor.run({ title = "Files", parser = parser.file })
  assert(vim.api.nvim_get_current_win() == origin)
  assert(vim.api.nvim_buf_get_name(0) == root .. "/a:12:34:b")
  assert(vim.fn.buflisted(root .. "/second file") == 1)
  assert(vim.deep_equal(previous, vim.fn.getqflist()))
  local tabs = #vim.api.nvim_list_tabpages()
  local origin_tab = vim.api.nvim_get_current_tabpage()
  fzf.run = function(_, callback)
    callback({ root .. "/second file" }, "ctrl-t")
  end
  processor.run({ title = "Files", parser = parser.file })
  assert(#vim.api.nvim_list_tabpages() == tabs + 1)
  assert(vim.api.nvim_get_current_tabpage() ~= origin_tab)
  assert(vim.api.nvim_buf_get_name(0) == root .. "/second file")
  vim.cmd("tabclose")
  assert(vim.api.nvim_get_current_tabpage() == origin_tab)
  assert(vim.deep_equal(previous, vim.fn.getqflist()))
  local selections = { root .. "/a:12:34:b", root .. "/second file" }
  for _, key in ipairs({ "ctrl-t", "ctrl-v", "ctrl-x" }) do
    local before_tabs = #vim.api.nvim_list_tabpages()
    local before_wins = vim.api.nvim_tabpage_list_wins(origin_tab)
    local original_windows = {}
    for _, win in ipairs(before_wins) do original_windows[win] = true end
    fzf.run = function(_, callback) callback(selections, key) end
    processor.run({ title = "Files", parser = parser.file })
    local opened = {}
    if key == "ctrl-t" then
      assert(#vim.api.nvim_list_tabpages() == before_tabs + #selections)
      for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
        if tab ~= origin_tab then
          local win = vim.api.nvim_tabpage_get_win(tab)
          opened[vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win))] = true
        end
      end
      vim.api.nvim_set_current_tabpage(origin_tab)
      vim.cmd("tabonly")
    else
      local wins = vim.api.nvim_tabpage_list_wins(origin_tab)
      assert(#wins == #before_wins + #selections)
      for _, win in ipairs(wins) do
        if not original_windows[win] then
          opened[vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win))] = true
          vim.api.nvim_win_close(win, false)
        end
      end
    end
    for _, filename in ipairs(selections) do assert(opened[filename], filename) end
    assert(vim.deep_equal(previous, vim.fn.getqflist()))
    vim.api.nvim_set_current_win(origin)
  end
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

-- Mock terminal jobs to verify session lifecycle without requiring fzf.
local saved_start, saved_stop, saved_notify = vim.fn.jobstart, vim.fn.jobstop, vim.notify
local exit, stopped, launched
local before = #vim.api.nvim_list_wins()
local success, failure = pcall(function()
  local notices = {}
  vim.notify = function(message) notices[#notices + 1] = message end
  vim.fn.jobstart = function() return -1 end
  local opts = { lines = { "test" }, cwd = original_cwd }
  local callback = function() error("unexpected selection") end
  for _ = 1, 2 do
    fzf.run(opts, callback)
    assert(#vim.api.nvim_list_wins() == before)
  end
  assert(#notices == 2)
  assert(notices[1]:find("Cannot start fzf job", 1, true))
  vim.fn.jobstart = function(_, job_opts)
    launched = (launched or 0) + 1
    exit = job_opts.on_exit
    return 123
  end
  vim.fn.jobstop = function(id) stopped = id end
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
print("Finder lifecycle tests passed")
