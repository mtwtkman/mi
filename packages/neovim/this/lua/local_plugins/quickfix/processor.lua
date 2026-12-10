local fzf = require("local_plugins.quickfix.fzf")
local M = {}

function M.run(opts)
  local cwd = vim.fn.getcwd()
  local origin_buf = vim.api.nvim_get_current_buf()
  opts.cwd = cwd

  fzf.run(opts, function(lines)
    local items = {}
    for _, line in ipairs(lines) do
      local res = opts.parser(line, origin_buf)
      if res then
        local item = {
          text = res.text or opts.title,
          lnum = res.lnum or 1,
          col = res.col or 1,
        }
        if res.bufnr and vim.api.nvim_buf_is_valid(res.bufnr) then
          item.bufnr = res.bufnr
        elseif res.filename and res.filename ~= "" then
          item.filename = res.filename:sub(1, 1) == "/" and res.filename
            or vim.fs.joinpath(cwd, res.filename)
        end
        if item.bufnr or item.filename then
          items[#items + 1] = item
        end
      end
    end

    if #items == 0 then return end
    vim.fn.setqflist({}, "r", { title = opts.title, items = items })
    vim.cmd("botright copen 10")
    local win = vim.fn.getqflist({ winid = 0 }).winid
    if win > 0 then vim.api.nvim_set_current_win(win) end
  end)
end

return M
