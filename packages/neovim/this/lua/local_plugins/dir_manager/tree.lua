local M = {}
local api, fs = vim.api, vim.fs
local ns = api.nvim_create_namespace("mi.dir_tree")
local states = {}

local function encode(path)
  return (path:gsub("\n", "\0"))
end

function M.collect(root, expanded)
  local entries = {}
  local function walk(relative, prefix)
    local children = {}
    local path = relative == "" and root or fs.joinpath(root, relative)
    for name, kind, err in fs.dir(path, { plain = true, err = true }) do
      if err then return end
      local child = relative == "" and name or relative .. "/" .. name
      local directory = kind == "directory"
      local link_dir = kind == "link" and vim.fn.isdirectory(fs.joinpath(root, child)) == 1
      children[#children + 1] = { path = child, directory = directory or link_dir, expandable = directory }
    end
    table.sort(children, function(a, b)
      if a.directory ~= b.directory then return a.directory end
      return a.path < b.path
    end)
    for i, entry in ipairs(children) do
      local last = i == #children
      entry.prefix = prefix .. (last and "└─ " or "├─ ")
      entries[#entries + 1] = entry
      if entry.expandable and expanded[entry.path] then
        walk(entry.path, prefix .. (last and "   " or "│  "))
      end
    end
  end
  walk("", "")
  return entries
end

local function render(buf)
  local state = states[buf]
  if not state or vim.bo[buf].filetype ~= "directory" then return end
  local entries = M.collect(api.nvim_buf_get_name(buf), state.expanded)
  local lines = {}
  for i, entry in ipairs(entries) do
    lines[i] = encode(entry.path) .. (entry.directory and "/" or "")
  end
  local modifiable, readonly = vim.bo[buf].modifiable, vim.bo[buf].readonly
  vim.bo[buf].readonly = false
  vim.bo[buf].modifiable = true
  local ok, err = pcall(function()
    api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    for i, entry in ipairs(entries) do
      local marker = entry.expandable and (state.expanded[entry.path] and "▼ " or "▶ ") or ""
      local parent = entry.path:match("^.*/") or ""
      if #parent > 0 then
        api.nvim_buf_set_extmark(buf, ns, i - 1, 0, {
          end_col = #parent, conceal = "",
        })
      end
      api.nvim_buf_set_extmark(buf, ns, i - 1, 0, {
        virt_text = { { entry.prefix .. marker, "NonText" } }, virt_text_pos = "inline",
      })
    end
    state.entries = entries
  end)
  vim.bo[buf].modified = false
  vim.bo[buf].modifiable = modifiable
  vim.bo[buf].readonly = readonly
  if not ok then error(err) end
end

local function select_path(state, path)
  for i, entry in ipairs(state.entries or {}) do
    if entry.path == path then
      api.nvim_win_set_cursor(0, { i, 0 })
      return
    end
  end
end

function M.attach(buf)
  if states[buf] then return end
  local state = { expanded = {} }
  states[buf] = state
  local group = api.nvim_create_augroup("mi.dir_tree." .. buf, { clear = true })
  local function window_options()
    vim.wo.conceallevel = 2
    vim.wo.concealcursor = "nvic"
  end
  api.nvim_create_autocmd("User", {
    group = group, pattern = "DirReadPost",
    callback = function()
      if api.nvim_get_current_buf() == buf then render(buf) end
    end,
  })
  api.nvim_create_autocmd("BufWinEnter", { group = group, buffer = buf, callback = window_options })
  api.nvim_create_autocmd("BufWipeout", {
    group = group, buffer = buf, once = true,
    callback = function() states[buf] = nil; api.nvim_del_augroup_by_id(group) end,
  })
  local function toggle(mode)
    local entry = state.entries and state.entries[api.nvim_win_get_cursor(0)[1]]
    if not entry then return end
    local path = entry.path
    if mode == "close" and not state.expanded[path] then
      path = path:match("^(.*)/[^/]+$")
      if not path then return end
    elseif not entry.expandable then
      return
    end
    state.expanded[path] = mode ~= "close" and (mode == "open" or not state.expanded[path]) or nil
    render(buf)
    select_path(state, path)
  end
  for key, mode in pairs({ l = "open", h = "close", za = "toggle" }) do
    vim.keymap.set("n", key, function() toggle(mode) end, { buffer = buf, silent = true, desc = "Directory tree: " .. mode })
  end
  vim.keymap.set("n", "zM", function()
    state.expanded = {}
    render(buf)
  end, { buffer = buf, silent = true, desc = "Collapse directory tree" })
  window_options()
  render(buf)
  local previous = vim.b[buf].undo_ftplugin
  vim.b[buf].undo_ftplugin = (previous and previous .. " | " or "")
    .. "setlocal conceallevel< concealcursor< | silent! nunmap <buffer> l | silent! nunmap <buffer> h | silent! nunmap <buffer> za | silent! nunmap <buffer> zM"
end

return M
