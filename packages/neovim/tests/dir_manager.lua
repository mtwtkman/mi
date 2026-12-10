local api, uv = vim.api, vim.uv
local root = vim.fn.tempname()
assert(uv.fs_mkdir(root, 448))
local oldwin = api.nvim_get_current_win()
local ok, err = pcall(function()
  vim.cmd("new")
  -- Full startup tests run from -c before VimEnter; native dir defers its
  -- initial directory handling until that event. Exercise the real startup hook.
  vim.cmd.edit({ args = { root }, magic = { file = false, bar = false } })
  if vim.v.vim_did_enter == 0 then
    api.nvim_exec_autocmds("VimEnter", { group = "nvim.dir", modeline = false })
  end
  assert(vim.bo.filetype == "directory", "Native directory listing not active")
  local buf = api.nvim_get_current_buf()
  for _, key in ipairs({ "r", "m", "d", "c", "C" }) do
    assert(vim.fn.maparg(key, "n", false, true).buffer == 1, "Missing directory mapping: " .. key)
  end
  for _, plug in ipairs({ "open", "up", "reload" }) do
    assert(vim.fn.maparg("<Plug>(nvim-dir-" .. plug .. ")", "n") ~= "", "Missing native directory action: " .. plug)
  end
  local dm = require("local_plugins.dir_manager")
  local function path(name) return root .. "/" .. name end
  assert(dm.entry(root, "folder/") == path("folder"))
  assert(dm.entry(root, "a\0b") == path("a\nb"))
  assert(not dm.entry(root, "../"))
  assert(dm.destination(root, "a") == path("a"))
  assert(dm.destination(root, "/tmp/a") == "/tmp/a")
  assert(dm.change("create_file", nil, path("a"), buf))
  assert(not dm.change("create_file", nil, path("a"), buf))
  assert(dm.change("create_directory", nil, path("folder"), buf))
  assert(dm.change("rename", path("a"), path("b"), buf))
  assert(not uv.fs_lstat(path("a")))
  assert(dm.change("move", path("b"), path("folder/b"), buf))
  assert(not dm.change("delete", path("folder"), nil, buf))
  assert(uv.fs_symlink(path("missing"), path("link")))
  assert(not dm.change("rename", path("folder/b"), path("link"), buf))
  assert(dm.change("delete", path("link"), nil, buf))
  local opened = vim.fn.bufadd(path("folder/b"))
  vim.fn.bufload(opened)
  assert(not dm.change("delete", path("folder/b"), nil, buf))
  api.nvim_buf_delete(opened, { force = true })
  assert(dm.change("delete", path("folder/b"), nil, buf))
  assert(dm.change("delete", path("folder"), nil, buf))
  local saved_input = vim.ui.input
  vim.ui.input = function(_, cb) cb("mapped") end
  local mapped_ok, mapped_err = pcall(vim.fn.maparg("c", "n", false, true).callback)
  vim.ui.input = saved_input
  assert(mapped_ok, mapped_err)
  assert(uv.fs_lstat(path("mapped")))
  api.nvim_feedkeys("", "x", false)
  assert(vim.wait(1000, function()
    return vim.tbl_contains(api.nvim_buf_get_lines(buf, 0, -1, false), "mapped")
  end))
  api.nvim_win_set_cursor(0, { 1, 0 })
  assert(api.nvim_get_current_line() == "mapped")
  local delete = vim.fn.maparg("d", "n", false, true).callback
  local function answer(value)
    vim.ui.input = function(opts, cb)
      assert(opts.prompt:find("[y/N]", 1, true))
      assert(opts.default == nil or opts.default == "")
      cb(value)
    end
    local success, failure = pcall(delete)
    vim.ui.input = saved_input
    assert(success, failure)
  end
  for _, value in ipairs({ "", "n", "N", "yes", "invalid" }) do
    answer(value)
    assert(uv.fs_lstat(path("mapped")), "Unexpected deletion: " .. value)
  end
  answer(nil)
  assert(uv.fs_lstat(path("mapped")), "Cancellation deleted file")
  answer("y")
  assert(not uv.fs_lstat(path("mapped")))
  api.nvim_feedkeys("", "x", false)
  assert(vim.wait(1000, function()
    return not vim.tbl_contains(api.nvim_buf_get_lines(buf, 0, -1, false), "mapped")
  end))
  api.nvim_buf_delete(buf, { force = true })
end)
if api.nvim_win_is_valid(oldwin) then api.nvim_set_current_win(oldwin) end
vim.fn.delete(root, "rf")
assert(ok, err)
print("Native directory manager tests passed")
