local run = require("local_plugins.quickfix.processor").run
local parser = require("local_plugins.quickfix.parser")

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
  local previews = {}
  for _, buf in ipairs(buffers) do
    local name = buf.name
    if buf.loaded == 1 and name ~= ""
      and vim.bo[buf.bufnr].filetype ~= "directory"
      and vim.fn.isdirectory(name) == 0
      and not vim.b[buf.bufnr].is_fzf_term then
      local display = vim.bo[buf.bufnr].buftype == "terminal"
        and name or vim.fn.fnamemodify(name, ":~:.")
      lines[#lines + 1] = buf.bufnr .. "\t" .. display:gsub("\n", "\\n")
      previews[buf.bufnr] = vim.api.nvim_buf_get_lines(buf.bufnr, 0, -1, false)
    end
  end

  if #lines == 0 then
    vim.notify("No buffer history in this session.")
    return
  end

  run({
    lines = lines,
    title = "Buffers",
    previews = previews,
    fzf = { "--prompt=Buffers> ", "--delimiter=\t", "--with-nth=2..", "--tiebreak=index" },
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

local function grep_options(query, dynamic)
  local script = vim.api.nvim_get_runtime_file("lua/local_plugins/quickfix/grep.lua", false)[1]
  local command = require("local_plugins.quickfix.fzf").command
  local helper = { vim.v.progpath, "--headless", "-u", "NONE", "-i", "NONE", "-l", script }
  local source = vim.list_extend(vim.deepcopy(helper), { "search", query })
  local preview = command(vim.list_extend(vim.deepcopy(helper), { "preview" })) .. " {1} {2}"
  local options = {
    "--prompt=Grep> ", "--delimiter=\t", "--with-nth=4..",
    "--preview=" .. preview, "--preview-window=right:50%:border-left",
  }
  if dynamic then
    local reload = command(vim.list_extend(vim.deepcopy(helper), { "search" }))
    vim.list_extend(options, { "--disabled", "--query=" .. query,
      "--bind=change:reload:" .. reload .. " {q}" })
  end
  run({
    source = source, title = "Grep", allow_empty = true,
    fzf = options, parser = parser.structured_grep,
  })
end

function M.live_grep(query)
  grep_options(query and query ~= "" and query or "^", false)
end

function M.dynamic_grep(query)
  grep_options(query or "", true)
end

return M
