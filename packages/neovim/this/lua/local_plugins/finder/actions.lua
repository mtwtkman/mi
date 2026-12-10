local M = {}

function M.apply(items, key, origin_win, title)
  if #items == 0 then return end
  if not vim.api.nvim_win_is_valid(origin_win) then return end
  vim.api.nvim_set_current_win(origin_win)
  if key == "ctrl-q" then
    vim.fn.setqflist({}, "r", { title = title, items = items })
    vim.cmd("botright copen 10")
    local win = vim.fn.getqflist({ winid = 0 }).winid
    if win > 0 then vim.api.nvim_set_current_win(win) end
    return
  end

  -- Register all selections, even when only the first will be displayed.
  local buffers = {}
  for _, item in ipairs(items) do
    local buf = item.bufnr or vim.fn.bufadd(item.filename)
    if buf > 0 then
      vim.bo[buf].buflisted = true
      buffers[#buffers + 1] = { buf = buf, item = item }
    end
  end
  local split = ({ ["ctrl-v"] = "vsplit", ["ctrl-x"] = "split", ["ctrl-t"] = "tab split" })[key]
  local count = split and #buffers or math.min(1, #buffers)
  local first_win
  for i = 1, count do
    local entry = buffers[i]
    local ok, err = pcall(function()
      vim.fn.bufload(entry.buf)
      if split then vim.cmd(split) end
      local win = vim.api.nvim_get_current_win()
      vim.api.nvim_win_set_buf(win, entry.buf)
      if title ~= "Buffers" then
        local row = math.max(1, math.min(entry.item.lnum, vim.api.nvim_buf_line_count(entry.buf)))
        local line = vim.api.nvim_buf_get_lines(entry.buf, row - 1, row, false)[1] or ""
        local col = math.max(0, math.min(entry.item.col - 1, #line))
        vim.api.nvim_win_set_cursor(win, { row, col })
      end
      first_win = first_win or win
    end)
    if not ok then
      vim.notify(tostring(err), vim.log.levels.ERROR)
      break
    end
  end
  if first_win and vim.api.nvim_win_is_valid(first_win) then
    vim.api.nvim_set_current_win(first_win)
  end
end

return M
