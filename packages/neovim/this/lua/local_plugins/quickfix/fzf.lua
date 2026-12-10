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

  local session = { dir = vim.fn.tempname() }
  session.output = session.dir .. "/output"
  session.status = session.dir .. "/status"
  active = session

  local function cleanup()
    if active ~= session then return end
    active = nil
    if session.watch then pcall(vim.api.nvim_del_autocmd, session.watch) end
    if session.job then pcall(vim.fn.jobstop, session.job) end
    if session.win and vim.api.nvim_win_is_valid(session.win) then
      pcall(vim.api.nvim_win_close, session.win, true)
    end
    if session.buf and vim.api.nvim_buf_is_valid(session.buf) then
      pcall(vim.api.nvim_buf_delete, session.buf, { force = true })
    end
    if session.created then vim.fn.delete(session.dir, "rf") end
  end

  local ok, err = pcall(function()
    assert(vim.fn.mkdir(session.dir, "p", 448) == 1, "Cannot create finder directory")
    session.created = true
    local source
    if opts.lines then
      session.input = session.dir .. "/input"
      assert(vim.fn.writefile(opts.lines, session.input) == 0, "Cannot write finder input")
      source = "cat < " .. quote(session.input)
    else
      source = command(opts.source)
    end

    local argv = {
      "fzf", "--multi", "--reverse", "--extended", "--inline-info", "--prompt=fzf>",
      "--bind=ctrl-f:page-down,ctrl-b:page-up,ctrl-^:first,ctrl-/:last",
      "--color=bg:#000000,fg:#ffffff,bg+:#c0c0c0,fg+:#ffffff,hl:#99ccff,hl+:#3399ff",
    }
    if opts.previews then
      session.preview_dir = session.dir .. "/preview"
      assert(vim.fn.mkdir(session.preview_dir, "p", 448) == 1, "Cannot create preview directory")
      for id, lines in pairs(opts.previews) do
        assert(vim.fn.writefile(lines, session.preview_dir .. "/" .. id) == 0, "Cannot write preview")
      end
      argv[#argv + 1] = "--preview=cat -- " .. quote(session.preview_dir) .. "/{1}"
    end
    vim.list_extend(argv, opts.fzf or {})
    local pipeline = "( " .. source .. "; printf '%s\\n' \"$?\" > "
      .. quote(session.status) .. " ) | " .. command(argv) .. " > " .. quote(session.output)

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
      env = { FZF_DEFAULT_OPTS = "", FZF_DEFAULT_OPTS_FILE = "", FZF_DEFAULT_COMMAND = "" },
      on_exit = function(_, code)
        vim.schedule(function()
          if active ~= session then return end
          local lines = {}
          if code == 0 then
            local read_ok, result = pcall(vim.fn.readfile, session.output)
            if read_ok then lines = result end
          end
          local source_status
          if vim.fn.filereadable(session.status) == 1 then
            local status_ok, status_lines = pcall(vim.fn.readfile, session.status)
            if status_ok then source_status = tonumber(status_lines[1]) end
          end
          session.job = nil
          cleanup()
          if source_status and source_status ~= 0
            and not (opts.allow_no_matches and source_status == 1)
            and source_status ~= 141 then
            vim.notify("Finder source exited with status " .. source_status, vim.log.levels.ERROR)
          elseif code == 0 then
            callback(lines)
          elseif code ~= 1 and code ~= 130 and code ~= 143 and code ~= 129 then
            vim.notify("Finder exited with status " .. code, vim.log.levels.WARN)
          end
        end)
      end,
    })
    assert(job > 0, "Cannot start fzf job")
    session.job = job
    session.watch = vim.api.nvim_create_autocmd("WinClosed", {
      pattern = tostring(session.win),
      once = true,
      callback = function()
        vim.schedule(function()
          if active == session then cleanup() end
        end)
      end,
    })
    vim.cmd("startinsert")
  end)

  if not ok then
    cleanup()
    vim.notify(tostring(err), vim.log.levels.ERROR)
  end
end

return M
