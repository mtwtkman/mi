local M = {}
local active

local function quote(arg)
  return "'" .. arg:gsub("'", "'\\''") .. "'"
end

local function command(argv)
  return table.concat(vim.tbl_map(quote, argv), " ")
end

M.command = command

function M.run(opts, callback)
  if active then
    vim.notify("Finder already running", vim.log.levels.WARN)
    return
  end

  local session = { dir = vim.fn.tempname() }
  active = session

  local function cleanup()
    if active ~= session then return end
    active = nil
    if session.watch then pcall(vim.api.nvim_del_autocmd, session.watch) end
    if session.resize then pcall(vim.api.nvim_del_autocmd, session.resize) end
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
    assert(vim.fn.mkdir(session.dir, "", 448) == 1, "Cannot create finder session")
    session.created = true
    local output = session.dir .. "/output"
    local status = session.dir .. "/status"
    local errors = session.dir .. "/errors"
    local source
    if opts.lines then
      local input = session.dir .. "/input"
      assert(vim.fn.writefile(opts.lines, input) == 0, "Cannot write finder input")
      source = "cat < " .. quote(input)
    else
      source = command(opts.source)
    end

    local argv = {
      "fzf", "--reverse", "--extended", "--multi", "--inline-info", "--ansi",
      "--prompt=fzf>", "--bind=ctrl-f:page-down,ctrl-b:page-up,ctrl-^:first,ctrl-/:last",
      "--color=bg:#000000,fg:#ffffff,bg+:#c0c0c0,fg+:#ffffff,hl:#99ccff,hl+:#3399ff",
    }
    vim.list_extend(argv, opts.fzf or {})
    if opts.previews then
      for id, lines in pairs(opts.previews) do
        assert(vim.fn.writefile(lines, session.dir .. "/preview-" .. id) == 0)
      end
      argv[#argv + 1] = "--preview=cat -- " .. quote(session.dir .. "/preview-") .. "{1}"
    end

    -- Keep source exit status separate from fzf's status.
    local pipeline = "( " .. source .. "; rc=$?; printf '%s\\n' \"$rc\" > "
      .. quote(status) .. " ) 2>" .. quote(errors) .. " | "
      .. command(argv) .. " > " .. quote(output)

    session.buf = vim.api.nvim_create_buf(false, true)
    vim.b[session.buf].is_fzf_term = true
    vim.bo[session.buf].bufhidden = "wipe"
    vim.bo[session.buf].swapfile = false
    local function dimensions()
      return { width = vim.o.columns, height = math.max(1, vim.o.lines - vim.o.cmdheight) }
    end
    session.win = vim.api.nvim_open_win(session.buf, true, vim.tbl_extend("force", dimensions(), {
      relative = "editor", col = 0, row = 0, style = "minimal",
    }))
    session.watch = vim.api.nvim_create_autocmd("WinClosed", {
      pattern = tostring(session.win), once = true,
      callback = function() vim.schedule(cleanup) end,
    })
    session.resize = vim.api.nvim_create_autocmd("VimResized", {
      callback = function()
        if vim.api.nvim_win_is_valid(session.win) then
          vim.api.nvim_win_set_config(session.win, dimensions())
        end
      end,
    })

    local job = vim.fn.jobstart({ "sh", "-c", pipeline }, {
      term = true,
      cwd = opts.cwd,
      env = { FZF_DEFAULT_OPTS = "", FZF_DEFAULT_OPTS_FILE = "", FZF_DEFAULT_COMMAND = "" },
      on_exit = function(_, code)
        vim.schedule(function()
          if active ~= session then return end
          session.job = nil
          local function read(path)
            local success, result = pcall(vim.fn.readfile, path)
            return success and result or {}
          end
          local source_code = tonumber(read(status)[1])
          local diagnostic = table.concat(read(errors), "\n")
          local lines = code == 0 and read(output) or {}
          cleanup()
          -- SIGPIPE is expected if fzf accepts before the source is exhausted.
          if source_code and source_code ~= 0 and source_code ~= 141
            and not (opts.allow_empty and source_code == 1) then
            vim.notify("Finder source failed (" .. source_code .. "): " .. diagnostic, vim.log.levels.ERROR)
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
    vim.cmd("startinsert")
  end)

  if not ok then
    cleanup()
    vim.notify(tostring(err), vim.log.levels.ERROR)
  end
end

return M
