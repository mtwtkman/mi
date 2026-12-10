local function open_qf_entry(cmd)
  local idx = vim.fn.line(".")
  local entry = vim.fn.getqflist()[idx]
  if not entry or entry.valid ~= 1 then return end

  vim.cmd("cclose")
  if cmd then vim.cmd(cmd) end
  vim.cmd(idx .. "cc")
  vim.cmd("normal! zz")
end

local group = vim.api.nvim_create_augroup("MiQuickfix" .. vim.api.nvim_get_current_buf(), { clear = true })

vim.api.nvim_create_autocmd("CursorMoved", {
  group = group,
  buffer = 0,
  callback = function()
    local qf_list = vim.fn.getqflist()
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
vim.keymap.set("n", "q", "<cmd>cclose<CR>", opts)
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
