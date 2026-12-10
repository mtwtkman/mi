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

  -- Register every selection as a listed buffer; show the first one.
  local buffers = {}
  for _, item in ipairs(items) do
    local buf = item.bufnr or vim.fn.bufadd(item.filename)
    if buf > 0 then
      vim.bo[buf].buflisted = true
      buffers[#buffers + 1] = { buf = buf, item = item }
    end
  end
  local first = buffers[1]
  if not first then return end
  local ok, err = pcall(function()
    vim.fn.bufload(first.buf)
    if key == "ctrl-v" then
      vim.cmd("vsplit")
    elseif key == "ctrl-x" then
      vim.cmd("split")
    elseif key == "ctrl-t" then
      vim.cmd("tab split")
    end
    local win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_buf(win, first.buf)
    if title ~= "Buffers" then
      local row = math.max(1, math.min(first.item.lnum, vim.api.nvim_buf_line_count(first.buf)))
      local line = vim.api.nvim_buf_get_lines(first.buf, row - 1, row, false)[1] or ""
      local col = math.max(0, math.min(first.item.col - 1, #line))
      vim.api.nvim_win_set_cursor(win, { row, col })
    end
  end)
  if not ok then vim.notify(tostring(err), vim.log.levels.ERROR) end
end

return M
