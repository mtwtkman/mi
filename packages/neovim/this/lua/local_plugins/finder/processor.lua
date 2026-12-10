local fzf = require("local_plugins.finder.fzf")
local actions = require("local_plugins.finder.actions")
local M = {}

function M.run(opts)
  local cwd = vim.fn.getcwd()
  local origin_win = vim.api.nvim_get_current_win()
  local origin_buf = vim.api.nvim_get_current_buf()
  opts.cwd = cwd

  fzf.run(opts, function(lines, key)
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

    actions.apply(items, key, origin_win, opts.title)
  end)
end

return M
