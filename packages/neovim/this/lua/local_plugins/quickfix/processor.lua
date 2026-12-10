local M = {}

function build_fzf_term_buffer(fzf_source_cmd, extra_opts)
  local temp_file = vim.fn.tempname()
  local cwd = vim.fn.getcwd()
  local origin_buf = vim.api.nvim_get_current_buf()
  local origin_path = vim.api.nvim_buf_get_name(origin_buf)

  local fzf_cmd = fzf_source_cmd .. " | fzf " .. (extra_opts or "") .. " > " .. temp_file

  local old_shada = vim.o.shada
  vim.o.shada = ""

  local function rollback_shada()
    vim.o.shada = old_shada
  end

  local buf = vim.api.nvim_create_buf(false, true)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = vim.o.columns,
    height = vim.o.lines,
    col = 0,
    row = 0,
    style = "minimal",
  })
  vim.api.nvim_win_set_buf(win, buf)
  vim.api.nvim_buf_set_var(buf, "is_fzf_term", true)
  vim.bo[buf].buflisted = false

  return {
    fzf_cmd = fzf_cmd,
    win = win,
    buf = buf,
    temp_file = temp_file,
    cwd = cwd,
    origin_buf = origin_buf,
    origin_path = origin_path,
    rollback_shada = rollback_shada
  }
end

function M.fzf_to_qf(fzf_source_cmd, label, extra_opts, parse_fn)
  local term = build_fzf_term_buffer(fzf_source_cmd, extra_opts)

  vim.fn.jobstart(term.fzf_cmd, {
    term = true,
    cwd = term.cwd,
    on_exit = function()
      term.rollback_shada()
      local lines = {}
      local f = io.open(term.temp_file, "r")
      if f then
        for line in f:lines() do table.insert(lines, line) end
        f:close()
      end
      os.remove(term.temp_file)

      if vim.api.nvim_win_is_valid(term.win) then
        vim.api.nvim_win_close(term.win, true)
      end
      if vim.api.nvim_buf_is_valid(term.buf) then
        vim.api.nvim_buf_delete(term.buf, { force = true })
      end

      if #lines <= 0 then return end

      local items = {}
      for _, line in ipairs(lines) do
        local res = parse_fn(line, term.origin_path)
        if not res then goto continue end
        local item = {
          text = res.text or label,
          lnum = res.lnum or 1,
          col = res.col or 1,
        }

        if res.bufnr then
          item.bufnr = res.bufnr
        elseif res.filename then
          local path = res.filename
          if path:sub(1, 2) == "~/" then
            path = vim.fs.joinpath(vim.env.HOME, path:sub(3))
          elseif path:sub(1, 1) ~= "/" then
            path = vim.fs.joinpath(term.cwd, path)
          end
          if path == term.origin_path then
            item.bufnr = term.origin_buf
          else
            item.filename = path
          end
        else
          goto continue
        end
        table.insert(items, item)
        ::continue::
      end

      if #items <= 0 then return end

      vim.fn.setqflist(items, "r")
      vim.fn.setqflist({}, "a", { title = label })
      vim.cmd("botright copen 10")
      local qf_winid = vim.fn.getqflist({ winid = 0 }).winid
      if qf_winid > 0 then vim.api.nvim_set_current_win(qf_winid) end
    end
  })
  vim.cmd("startinsert")
end

return M
