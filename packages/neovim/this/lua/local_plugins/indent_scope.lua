local M = {}
local api, fn = vim.api, vim.fn

-- Scope = contiguous nonblank lines at least as indented as the anchor.
-- Blank lines between those lines belong to the scope; edge blanks do not.
-- Use indent() rather than counting bytes so tabstop and mixed whitespace work.
local function at(line)
  local last = api.nvim_buf_line_count(0)
  local anchor = fn.prevnonblank(line)
  if anchor == 0 then
    anchor = fn.nextnonblank(line)
  end
  if anchor == 0 then
    return nil
  end
  local depth = fn.indent(anchor)
  -- Avoid treating a top-level line as the whole document.
  if depth <= 0 then
    return nil
  end
  local first, finish = anchor, anchor
  local before = first > 1 and fn.prevnonblank(first - 1) or 0
  while first > 1 and before > 0 and fn.indent(before) >= depth do
    first = before
    before = first > 1 and fn.prevnonblank(first - 1) or 0
  end
  local after = finish < last and fn.nextnonblank(finish + 1) or 0
  while after > 0 and fn.indent(after) >= depth do
    finish = after
    after = finish < last and fn.nextnonblank(finish + 1) or 0
  end
  return {
    first = first,
    last = finish,
    before = before > 0 and before or nil,
    after = after > 0 and after or nil,
  }
end

function M.scope(line, count)
  line = line or api.nvim_win_get_cursor(0)[1]
  local scope = at(line)
  -- Counts ascend through actual shallower indentation, not shiftwidth steps.
  for _ = 2, count or 1 do
    if not scope or not scope.before then
      return nil
    end
    scope = at(scope.before)
  end
  return scope
end

function M.select(around)
  local scope = M.scope(nil, vim.v.count1)
  if not scope then
    -- In operator-pending mode explicitly cancel, never apply the operator
    -- to an accidental fallback range. Leave existing visual selections alone.
    if api.nvim_get_mode().mode:sub(1, 2) == "no" then
      vim.cmd.normal({ "\027", bang = true })
    end
    return
  end
  local first = around and (scope.before or scope.first) or scope.first
  local last = around and (scope.after or scope.last) or scope.last
  local mode = api.nvim_get_mode().mode
  if mode == "v" or mode == "V" or mode == "\022" then
    vim.cmd.normal({ "\027", bang = true })
  end
  api.nvim_win_set_cursor(0, { first, 0 })
  vim.cmd.normal({ "V", bang = true })
  api.nvim_win_set_cursor(0, { last, 0 })
end

function M.move(up)
  local scope = M.scope(nil, vim.v.count1)
  if not scope then
    return
  end
  local line = up and (scope.before or scope.first) or (scope.after or scope.last)
  api.nvim_win_set_cursor(0, { line, 0 })
  vim.cmd.normal({ "^", bang = true })
end

return M
