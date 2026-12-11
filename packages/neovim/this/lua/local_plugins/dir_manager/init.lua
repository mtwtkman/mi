local M = {}
local api, uv = vim.api, vim.uv

local function fail(message)
  vim.notify("dir manager: " .. tostring(message), vim.log.levels.ERROR)
end

local function exists(path)
  local stat, err, code = uv.fs_lstat(path)
  if stat then return true end
  if code == "ENOENT" then return false end
  return nil, err
end

-- Do not expand shell variables or interpret a literal filename as a pattern.
local function basename(name)
  return name ~= "" and name ~= "." and name ~= ".."
    and not name:find("/", 1, true) and not name:find("%z")
end

function M.entry(dir, line)
  local name = line:gsub("/$", ""):gsub("%z", "\n")
  if name:sub(1, 1) == "/" or name:sub(-1) == "/" then return nil end
  local parts = vim.split(name, "/", { plain = true })
  for i, part in ipairs(parts) do
    if not basename(part) then return nil end
    -- Never operate through a symlink directory in a synthetic nested entry.
    if i < #parts then
      local parent = uv.fs_lstat(vim.fs.joinpath(dir, table.concat(parts, "/", 1, i)))
      if not parent or parent.type ~= "directory" then return nil end
    end
  end
  return vim.fs.joinpath(dir, name)
end

function M.destination(dir, input)
  if input == "" or input:find("%z") then return nil end
  if input:sub(1, 2) == "~/" then
    input = vim.fs.joinpath(uv.os_homedir(), input:sub(3))
  elseif input:sub(1, 1) ~= "/" then
    input = vim.fs.joinpath(dir, input)
  end
  return input
end

-- Reject changes to paths represented by loaded/listed buffers (including
-- descendants of a directory). Do not silently discard or rename edits.
local function buffer_conflict(path, ignore)
  local function canonical(p)
    return uv.fs_realpath(p) or p:gsub("/+$", "")
  end
  local real = canonical(path)
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if buf ~= ignore and (api.nvim_buf_is_loaded(buf) or vim.bo[buf].buflisted) then
      local name = api.nvim_buf_get_name(buf)
      if name ~= "" then
        name = name:gsub("/+$", "")
        local resolved = canonical(name)
        if name == path or name:sub(1, #path + 1) == path .. "/"
          or resolved == real or resolved:sub(1, #real + 1) == real .. "/" then
          return true
        end
      end
    end
  end
  return false
end

function M.change(action, source, target, buf)
  if action ~= "create_file" and action ~= "create_directory" then
    local stat, err = uv.fs_lstat(source)
    if not stat then return nil, err end
    if buffer_conflict(source, buf) then return nil, "Close buffers for the source first" end
    if action == "delete" then
      if stat.type == "directory" then return uv.fs_rmdir(source) end
      return uv.fs_unlink(source)
    end
  end
  local present, err = exists(target)
  if present == nil then return nil, err end
  if present then return nil, "Destination already exists" end
  if buffer_conflict(target, buf) then return nil, "Close buffers for the destination first" end
  if action == "create_directory" then return uv.fs_mkdir(target, 493) end
  if action == "create_file" then
    local fd, open_err = uv.fs_open(target, "wx", 438)
    if not fd then return nil, open_err end
    return uv.fs_close(fd)
  end
  return uv.fs_rename(source, target)
end

local function context(buf)
  if api.nvim_get_current_buf() ~= buf or vim.bo[buf].filetype ~= "directory" then return end
  local dir = api.nvim_buf_get_name(buf)
  if vim.fn.isdirectory(dir) ~= 1 then return end
  return dir, M.entry(dir, api.nvim_get_current_line())
end

local function run(buf, action)
  local dir, source = context(buf)
  if not dir then return end
  local creating = action == "create_file" or action == "create_directory"
  if not creating and not source then return fail("No entry selected") end

  local original_stat = source and uv.fs_lstat(source) or nil
  local function apply(target)
    if context(buf) ~= dir then return fail("Directory changed; retry the operation") end
    if not creating then
      local stat = uv.fs_lstat(source)
      if not original_stat or not stat or stat.dev ~= original_stat.dev or stat.ino ~= original_stat.ino then
        return fail("Selected entry changed; retry the operation")
      end
    end
    local ok, err = M.change(action, source, target, buf)
    if not ok then return fail(err) end
    api.nvim_feedkeys(vim.keycode("<Plug>(nvim-dir-reload)"), "m", false)
  end

  if action == "delete" then
    vim.ui.input({ prompt = "Delete " .. vim.fn.strtrans(source) .. "? [y/N] " }, function(input)
      if input == "y" or input == "Y" then apply() end
    end)
    return
  end

  local prompts = {
    rename = "Rename to: ", move = "Move to (path): ",
    create_file = "Create file: ", create_directory = "Create directory: ",
  }
  vim.ui.input({
    prompt = prompts[action],
    default = action == "rename" and vim.fs.basename(source) or nil,
    completion = action == "move" and "file" or nil,
  }, function(input)
    if not input or input == "" then return end
    local target
    if action == "move" then
      target = M.destination(dir, input)
      if target and vim.fn.isdirectory(target) == 1 then
        target = vim.fs.joinpath(target, vim.fs.basename(source))
      end
    elseif basename(input) then
      target = vim.fs.joinpath(action == "rename" and vim.fs.dirname(source) or dir, input)
    end
    if not target then return fail("Invalid destination") end
    if target == source then return end
    apply(target)
  end)
end

function M.attach(buf)
  require("local_plugins.dir_manager.tree").attach(buf)
  local undo = {}
  for key, action in pairs({
    r = "rename", m = "move", d = "delete", c = "create_file", C = "create_directory",
  }) do
    vim.keymap.set("n", key, function() run(buf, action) end, {
      buffer = buf, silent = true, desc = "Directory: " .. action,
    })
    undo[#undo + 1] = "silent! nunmap <buffer> " .. key
  end
  local previous = vim.b[buf].undo_ftplugin
  vim.b[buf].undo_ftplugin = (previous and previous .. " | " or "") .. table.concat(undo, " | ")
  require("local_plugins.dir_manager.help").attach(buf)
end

return M
