local qf_finder = require("local_plugins.quickfix")

local function copy_current_buffer_path(is_absolute, is_directory)
  local value = "%:."
  if is_directory == true then
    value = "%:.:h"
  end
  local content = vim.fn.expand(value)
  if is_absolute == true then
    content = vim.fs.abspath(content)
  end
  vim.fn.setreg("+", content)
  vim.fn.setreg('"', content)
end

vim.api.nvim_create_user_command("CopyCurrentFileRelativePath", function(params)
  copy_current_buffer_path(false, params.bang)
end, { bang = true })

vim.api.nvim_create_user_command("CopyCurrentFileAbsolutePath", function(params)
  copy_current_buffer_path(true, params.bang)
end, { bang = true })

local file_ops = require("local_plugins.dir_manager")

local function file_error(message)
  vim.notify(tostring(message), vim.log.levels.ERROR)
end

vim.api.nvim_create_user_command("RenameFile", function()
  local buf = vim.api.nvim_get_current_buf()
  local old_name = vim.api.nvim_buf_get_name(buf)
  if old_name == "" or vim.bo[buf].buftype ~= "" then
    return file_error("Current buffer is not a file")
  end
  if vim.bo[buf].modified then
    return file_error("Save the buffer before renaming")
  end
  local stat = vim.uv.fs_lstat(old_name)
  if not stat or stat.type ~= "file" then
    return file_error("Current path is not a regular file")
  end
  local input = vim.fn.input("Rename to: ", old_name, "file")
  local target = file_ops.destination(vim.fn.getcwd(), input)
  if not target or target == old_name then return end
  local ok, err = file_ops.change("rename", old_name, target, buf)
  if not ok then return file_error(err) end
  vim.api.nvim_buf_set_name(buf, target)
  print("Renamed to: " .. target)
end, {})

vim.api.nvim_create_user_command("CreateNewFile", function()
  local here = vim.fn.expand("%:p:h")
  local input = vim.fn.input("Create new file: ", here .. "/", "file")
  vim.cmd("redraw")
  local target = file_ops.destination(vim.fn.getcwd(), input)
  if not target then return end
  if vim.fn.filereadable(target) == 1 then
    local confirm = vim.fn.input("Already created. Open " .. target .. "? [y/N]: ")
    vim.cmd("redraw")
    if confirm ~= "y" and confirm ~= "Y" then return end
    vim.cmd.split({ args = { target }, magic = { file = false, bar = false } })
    return
  end
  local ok, err = file_ops.change("create_file", nil, target)
  if not ok then return file_error(err) end
  vim.cmd.split({ args = { target }, magic = { file = false, bar = false } })
  vim.cmd.startinsert()
  print("Created " .. target)
end, {})

local function resize_window_by_ratio(direction, percentage)
  local value = tonumber(percentage)
  if not value or value <= 0 or value > 100 then
    vim.notify("Resize percentage must be between 0 and 100 (exclusive of 0)", vim.log.levels.WARN)
    return
  end
  local ratio = value / 100
  if direction == "v" then
    vim.cmd("vertical resize " .. math.max(1, math.floor(vim.o.columns * ratio)))
  else
    vim.cmd("resize " .. math.max(1, math.floor(vim.o.lines * ratio)))
  end
  vim.opt.wfh = true
  vim.opt.wfw = true
end

vim.api.nvim_create_user_command("ResizeWindowHorizontal", function(params) resize_window_by_ratio("h", params.args) end, { nargs = 1 })
vim.api.nvim_create_user_command("ResizeWindowVertical", function(params) resize_window_by_ratio("v", params.args) end, { nargs = 1 })

vim.api.nvim_create_user_command("Grep", function(opts)
  qf_finder.live_grep(opts.args)
end, { nargs = "*" })

vim.api.nvim_create_user_command("LspLog", function()
  vim.cmd("tabe " .. vim.lsp.log.get_filename())
  vim.cmd("set ft=lsplog")
end, {})

vim.api.nvim_create_user_command("QuickfixView", function(opts)
  local output = vim.fn.execute(opts.args)
  vim.fn.setqflist({}, "r", {
    title = opts.args,
    lines = vim.split(output, "\n", { trimempty = true }),
  })
  vim.cmd("copen")
end, { nargs = 1, complete = 'command'})

vim.api.nvim_create_user_command("CleanupPackages", function(opts)
  require("plugins").cleanup(opts.bang)
end, { bang = true, desc = "Remove installed packages not declared in plugins.lua" })
