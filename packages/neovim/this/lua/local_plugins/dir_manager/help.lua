local M = {}
local api = vim.api

-- Native mappings point to <Plug> targets; custom mappings carry descriptions.
local native = {
  ["<Plug>(nvim-dir-open)"] = "Open entry",
  ["<Plug>(nvim-dir-up)"] = "Parent directory",
  ["<Plug>(nvim-dir-reload)"] = "Reload listing",
  ["<Plug>(nvim-dir-split)"] = "Open in horizontal split",
  ["<Plug>(nvim-dir-vsplit)"] = "Open in vertical split",
}

function M.lines(buf)
  local mappings = {}
  for _, map in ipairs(api.nvim_buf_get_keymap(buf, "n")) do
    local desc = native[map.rhs]
    if not desc and map.desc and map.desc:match("^Directory") then
      desc = map.desc:gsub("^Directory[^:]*:%s*", ""):gsub("_", " ")
    end
    if desc and not map.lhs:match("^<Plug>") then
      mappings[#mappings + 1] = { key = map.lhs, desc = desc }
    end
  end
  table.sort(mappings, function(a, b) return a.key < b.key end)
  local lines = {}
  for _, map in ipairs(mappings) do
    lines[#lines + 1] = string.format("  %-12s %s", map.key, map.desc)
  end
  lines[#lines + 1] = ""
  lines[#lines + 1] = "  q / Esc      Close help"
  return lines
end

function M.open(source)
  local lines = M.lines(source)
  local width = 1
  for _, line in ipairs(lines) do
    width = math.max(width, vim.fn.strdisplaywidth(line))
  end
  width = math.min(width + 2, math.max(1, vim.o.columns - 2))
  local available = math.max(1, vim.o.lines - vim.o.cmdheight)
  local height = math.min(#lines, math.max(1, available - 2))
  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  local win = api.nvim_open_win(buf, true, {
    relative = "editor", style = "minimal", border = "rounded",
    width = width, height = height,
    row = math.max(0, math.floor((available - height - 2) / 2)),
    col = math.max(0, math.floor((vim.o.columns - width - 2) / 2)),
    title = " Directory keymaps ", title_pos = "center",
  })
  for _, key in ipairs({ "q", "<Esc>", "g?" }) do
    vim.keymap.set("n", key, function()
      if api.nvim_win_is_valid(win) then api.nvim_win_close(win, true) end
    end, { buffer = buf, silent = true, nowait = true })
  end
end

function M.attach(buf)
  vim.keymap.set("n", "g?", function() M.open(buf) end, {
    buffer = buf, silent = true, desc = "Directory: Show keymaps",
  })
  local previous = vim.b[buf].undo_ftplugin
  vim.b[buf].undo_ftplugin = (previous and previous .. " | " or "") .. "silent! nunmap <buffer> g?"
end

return M
