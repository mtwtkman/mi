local M = {}
local active

local function quote(arg)
  return "'" .. arg:gsub("'", "'\\''") .. "'"
end

function M.command(argv)
  return table.concat(vim.tbl_map(quote, argv), " ")
end

local defaults = {
  "--reverse", "--extended", "--multi", "--inline-info",
  "--expect=ctrl-q,ctrl-v,ctrl-x,ctrl-t",
  "--prompt=fzf>", "--ansi",
  "--bind=ctrl-f:page-down,ctrl-b:page-up,ctrl-^:first,ctrl-/:last",
  "--color=bg:#000000,fg:#ffffff,bg+:#c0c0c0,fg+:#ffffff,hl:#99ccff,hl+:#3399ff",
}

function M.run(opts, callback)
  if active then
    vim.notify("Finder already running", vim.log.levels.WARN)
    return
  end

  local session = {}
  active = session

  local function cleanup(stop)
    if active ~= session then return end
    active = nil
    if session.group then pcall(vim.api.nvim_del_augroup_by_id, session.group) end
    if stop and session.job and session.job > 0 then pcall(vim.fn.jobstop, session.job) end
    if session.win and vim.api.nvim_win_is_valid(session.win) then
      pcall(vim.api.nvim_win_close, session.win, true)
    end
    if session.buf and vim.api.nvim_buf_is_valid(session.buf) then
      pcall(vim.api.nvim_buf_delete, session.buf, { force = true })
    end
    if session.created then vim.fn.delete(session.dir, "rf") end
  end

  local ok, err = pcall(function()
    session.dir = vim.fn.tempname()
    assert(vim.fn.mkdir(session.dir, "", 448) == 1, "Cannot create finder workspace")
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
      assert(vim.fn.executable(opts.source[1]) == 1, "Missing executable: " .. opts.source[1])
      source = M.command(opts.source)
    end
    if opts.prepare then opts.prepare(session.dir) end
    local argv = { "fzf" }
    vim.list_extend(argv, defaults)
    vim.list_extend(argv, opts.fzf or {})
    if opts.preview_buffers then
      vim.list_extend(argv, {
        "--preview=cat -- " .. quote(session.dir) .. "/buffer-{1}",
      })
    end

    -- The status file distinguishes a producer error from ordinary fzf cancellation.
    -- A producer terminated early by a successful selection may not write a status.
    local pipeline = "( " .. source .. "; rc=$?; printf '%s\\n' \"$rc\" > "
      .. quote(status) .. " ) 2>" .. quote(errors) .. " | " .. M.command(argv) .. " > " .. quote(output)

    session.buf = vim.api.nvim_create_buf(false, true)
    vim.b[session.buf].is_fzf_term = true
    vim.bo[session.buf].bufhidden = "wipe"
    vim.bo[session.buf].swapfile = false
    session.win = vim.api.nvim_open_win(session.buf, true, {
      relative = "editor",
      width = vim.o.columns,
      height = math.max(1, vim.o.lines - vim.o.cmdheight),
      col = 0, row = 0, style = "minimal",
    })
    session.group = vim.api.nvim_create_augroup("MiFinderSession", { clear = true })
    vim.api.nvim_create_autocmd("WinClosed", {
      group = session.group, pattern = tostring(session.win),
      callback = function() vim.schedule(function() cleanup(true) end) end,
    })
    vim.api.nvim_create_autocmd("VimResized", {
      group = session.group,
      callback = function()
        if vim.api.nvim_win_is_valid(session.win) then
          vim.api.nvim_win_set_config(session.win, {
            relative = "editor", col = 0, row = 0,
            width = vim.o.columns,
            height = math.max(1, vim.o.lines - vim.o.cmdheight),
          })
        end
      end,
    })

    session.job = vim.fn.jobstart({ "sh", "-c", pipeline }, {
      term = true, cwd = opts.cwd,
      env = { FZF_DEFAULT_OPTS = "", FZF_DEFAULT_OPTS_FILE = "", FZF_DEFAULT_COMMAND = "" },
      on_exit = function(_, code)
        vim.schedule(function()
          if active ~= session then return end
          local function read(path)
            if vim.fn.filereadable(path) ~= 1 then return nil end
            local success, result = pcall(vim.fn.readfile, path)
            return success and result or nil
          end
          local result = code == 0 and read(output) or nil
          local producer = tonumber((read(status) or {})[1])
          local diagnostic = table.concat(read(errors) or {}, "\n")
          cleanup(false)
          if producer and producer ~= 0 and producer ~= 141
            and not (opts.allow_no_match and producer == 1) then
            vim.notify("Finder source exited with status " .. producer
              .. (diagnostic == "" and "" or ": " .. diagnostic), vim.log.levels.ERROR)
          elseif code == 0 and result then
            local key = table.remove(result, 1)
            callback(result, key)
          elseif code ~= 1 and code ~= 130 and code ~= 143 and code ~= 129 then
            vim.notify("Finder exited with status " .. code, vim.log.levels.WARN)
          end
        end)
      end,
    })
    assert(session.job > 0, "Cannot start fzf job")
    vim.cmd("startinsert")
  end)

  if not ok then
    cleanup(true)
    vim.notify(tostring(err), vim.log.levels.ERROR)
  end
end

return M
