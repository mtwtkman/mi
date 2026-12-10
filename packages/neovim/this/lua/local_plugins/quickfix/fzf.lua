local M = {}
local active

-- The pipeline runs in POSIX sh; quote every argument centrally.
local function quote(arg)
  return "'" .. arg:gsub("'", "'\\''") .. "'"
end

local function command(argv)
  return table.concat(vim.tbl_map(quote, argv), " ")
end

function M.run(opts, callback)
  if active then
    vim.notify("Finder already running", vim.log.levels.WARN)
    return
  end

  local session = { output = vim.fn.tempname() }
  active = session

  local function cleanup()
    if active ~= session then return end
    if session.win and vim.api.nvim_win_is_valid(session.win) then
      pcall(vim.api.nvim_win_close, session.win, true)
    end
    if session.buf and vim.api.nvim_buf_is_valid(session.buf) then
      pcall(vim.api.nvim_buf_delete, session.buf, { force = true })
    end
    if session.input then os.remove(session.input) end
    os.remove(session.output)
    active = nil
  end

  local ok, err = pcall(function()
    local source
    if opts.lines then
      session.input = vim.fn.tempname()
      assert(vim.fn.writefile(opts.lines, session.input) == 0, "Cannot write finder input")
      source = "cat < " .. quote(session.input)
    else
      source = command(opts.source)
    end

    local argv = { "fzf", "--multi", "--bind=ctrl-v:ignore" }
    vim.list_extend(argv, opts.fzf or {})
    local pipeline = source .. " | " .. command(argv) .. " > " .. quote(session.output)

    session.buf = vim.api.nvim_create_buf(false, true)
    vim.b[session.buf].is_fzf_term = true
    vim.bo[session.buf].bufhidden = "wipe"
    vim.bo[session.buf].swapfile = false
    session.win = vim.api.nvim_open_win(session.buf, true, {
      relative = "editor",
      width = vim.o.columns,
      height = math.max(1, vim.o.lines - vim.o.cmdheight),
      col = 0,
      row = 0,
      style = "minimal",
    })

    local job = vim.fn.jobstart({ "sh", "-c", pipeline }, {
      term = true,
      cwd = opts.cwd,
      on_exit = function(_, code)
        vim.schedule(function()
          if active ~= session then return end
          local lines = {}
          if code == 0 then
            local read_ok, result = pcall(vim.fn.readfile, session.output)
            if read_ok then lines = result end
          end
          cleanup()
          if code == 0 then
            callback(lines)
          elseif code ~= 1 and code ~= 130 and code ~= 143 and code ~= 129 then
            vim.notify("Finder exited with status " .. code, vim.log.levels.WARN)
          end
        end)
      end,
    })
    assert(job > 0, "Cannot start fzf job")
    vim.cmd("startinsert")
  end)

  if not ok then
    cleanup()
    vim.notify(tostring(err), vim.log.levels.ERROR)
  end
end

return M
