local run = require("local_plugins.quickfix.processor").run
local parser = require("local_plugins.quickfix.parser")
local command = require("local_plugins.quickfix.fzf").command

local M = {}

function M.find_files()
  run({
    source = { "fd", "--type", "f", "-H", "-E", ".git", "--strip-cwd-prefix" },
    title = "Files",
    fzf = { "--preview=cat -- {}" },
    parser = parser.file,
  })
end

function M.find_recent_buffers()
  local buffers = vim.fn.getbufinfo({ buflisted = 1 })
  table.sort(buffers, function(a, b)
    if a.lastused == b.lastused then return a.bufnr > b.bufnr end
    return a.lastused > b.lastused
  end)

  local lines = {}
  local ids = {}
  for _, buf in ipairs(buffers) do
    local name = buf.name
    if buf.loaded == 1 and name ~= ""
      and vim.bo[buf.bufnr].filetype ~= "directory"
      and vim.fn.isdirectory(name) == 0
      and not vim.b[buf.bufnr].is_fzf_term then
      local display = vim.bo[buf.bufnr].buftype == "terminal"
        and name or vim.fn.fnamemodify(name, ":~:.")
      ids[#ids + 1] = buf.bufnr
      lines[#lines + 1] = buf.bufnr .. "\t" .. display:gsub("\n", "\\n")
    end
  end

  if #lines == 0 then
    vim.notify("No buffer history in this session.")
    return
  end

  run({
    lines = lines,
    title = "Buffers",
    fzf = { "--prompt=Buffers> ", "--delimiter=\t", "--with-nth=2..", "--tiebreak=index" },
    preview_buffers = true,
    prepare = function(dir)
      for _, id in ipairs(ids) do
        vim.fn.writefile(vim.api.nvim_buf_get_lines(id, 0, -1, false), dir .. "/buffer-" .. id)
      end
    end,
    parser = parser.buffer,
  })
end

function M.buffer_search()
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  for i, line in ipairs(lines) do
    lines[i] = i .. ":" .. line
  end

  run({
    lines = lines,
    title = "Buffer Search",
    fzf = { "--no-preview" },
    parser = parser.buffer_local,
  })
end

function M.live_grep(query)
  if vim.fn.executable("rg") ~= 1 then
    vim.notify("Missing executable: rg", vim.log.levels.ERROR)
    return
  end
  local search_query = query or ""
  local preview = string.format(
    "cat -- {1} | sed '{2}s/.*/%s&%s/'",
    string.char(27) .. "[1;4m",
    string.char(27) .. "[0m"
  )
  local reload = "if [ -n {q} ]; then " .. command({
    "rg", "--no-heading", "--with-filename", "--line-number", "--column",
    "--color=never", "--smart-case", "--",
  }) .. " {q} . || test $? -eq 1; fi"
  run({
    lines = {},
    title = "Grep",
    fzf = {
      "--prompt=Grep> ",
      "--disabled",
      "--query=" .. search_query,
      "--bind=start:reload:" .. reload,
      "--bind=change:reload:" .. reload,
      "--delimiter=:",
      "--preview=" .. preview,
      "--preview-window=right:50%:border-left:+{2}-/2:~3",
    },
    parser = parser.grep,
  })
end

return M
