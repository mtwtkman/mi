local function is_loclist()
  return vim.fn.getwininfo(vim.api.nvim_get_current_win())[1].loclist == 1
end

local function get_entries()
  if is_loclist() then return vim.fn.getloclist(0) end
  return vim.fn.getqflist()
end

local function close_list()
  vim.cmd(is_loclist() and "lclose" or "cclose")
end

local function open_qf_entry(cmd)
  local idx = vim.fn.line(".")
  local entry = get_entries()[idx]
  if not entry or entry.valid ~= 1 then return end

  local loclist = is_loclist()
  if loclist then
    if not cmd then
      vim.cmd(idx .. "ll")
      vim.cmd("lclose")
    else
      local owner = vim.fn.getloclist(0, { filewinid = 0 }).filewinid
      if owner == 0 or not vim.api.nvim_win_is_valid(owner) then return end
      local list = vim.fn.getloclist(0, { items = 0, title = 0, context = 0, idx = 0 })
      vim.cmd("lclose")
      vim.api.nvim_set_current_win(owner)
      vim.cmd(cmd)
      -- A split normally inherits the location list; restore it if needed.
      if #vim.fn.getloclist(0) == 0 then
        vim.fn.setloclist(0, {}, " ", list)
      end
      vim.cmd(idx .. "ll")
    end
  else
    vim.cmd("cclose")
    if cmd then vim.cmd(cmd) end
    vim.cmd(idx .. "cc")
  end
  vim.cmd("normal! zz")
end

local function move_entry(direction)
  local prefix = is_loclist() and "l" or "c"
  vim.cmd(vim.v.count1 .. prefix .. direction)
end

local group = vim.api.nvim_create_augroup("MiQuickfix" .. vim.api.nvim_get_current_buf(), { clear = true })

vim.api.nvim_create_autocmd("CursorMoved", {
  group = group,
  buffer = 0,
  callback = function()
    local qf_list = get_entries()
    if #qf_list <= 1 then return end

    local entry = qf_list[vim.fn.line(".")]
    if not entry or entry.valid ~= 1 or entry.bufnr <= 0 then return end
    local fname = vim.api.nvim_buf_get_name(entry.bufnr)
    if fname == "" then return end
    vim.cmd("pedit " .. vim.fn.fnameescape(fname))

    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if vim.wo[win].previewwindow then
        local buf = vim.api.nvim_win_get_buf(win)
        local row = math.max(1, math.min(entry.lnum, vim.api.nvim_buf_line_count(buf)))
        local line = vim.api.nvim_buf_get_lines(buf, row - 1, row, false)[1] or ""
        local col = math.max(0, math.min(entry.col - 1, #line))
        vim.api.nvim_win_set_cursor(win, { row, col })
        vim.api.nvim_win_call(win, function() vim.cmd("normal! zz") end)
        break
      end
    end
  end,
})

vim.wo.wrap = false
local opts = { buffer = true, silent = true }
vim.keymap.set("n", "q", close_list, opts)
vim.keymap.set("n", "]q", function() move_entry("next") end, opts)
vim.keymap.set("n", "[q", function() move_entry("previous") end, opts)
vim.keymap.set("n", "<CR>", function() open_qf_entry() end, opts)
vim.keymap.set("n", "o", function() open_qf_entry() end, opts)
vim.keymap.set("n", "s", function() open_qf_entry("split") end, opts)
vim.keymap.set("n", "v", function() open_qf_entry("vsplit") end, opts)
vim.keymap.set("n", "t", function() open_qf_entry("tab split") end, opts)

vim.api.nvim_create_autocmd("BufWinLeave", {
  group = group,
  buffer = 0,
  callback = function()
    vim.cmd("pclose")
  end,
})
