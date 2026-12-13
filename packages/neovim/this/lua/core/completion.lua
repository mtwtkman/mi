local M = {}
local snippets = require("local_plugins.snippets")

local function before_cursor()
  local col = vim.api.nvim_win_get_cursor(0)[2]
  return vim.api.nvim_get_current_line():sub(1, col)
end

local function has_context()
  local prefix = before_cursor()
  return vim.fn.match(prefix, [[\k$]]) >= 0
    or prefix:sub(-1) == "." or prefix:sub(-1) == "/"
end

function M.lsp_complete(findstart, base)
  if findstart == 1 and not has_context() then return -3 end
  return vim.lsp.omnifunc(findstart, base)
end

function M.down_key()
  if vim.fn.pumvisible() == 1 then return "<C-n>" end
  if vim.bo.buftype ~= "prompt" and has_context() then return "<C-n>" end
  return "<Down>"
end

function M.snippet_complete(findstart, base)
  local available = snippets.get(vim.bo.filetype)
  if findstart == 1 then
    if not available then return -3 end
    local prefix = before_cursor()
    local token = prefix:match("[%w_]+$")
    if not token then return -3 end
    return #prefix - #token
  end
  if base == "" then return {} end
  local items = {}
  for trigger, body in pairs(available or {}) do
    if trigger:sub(1, #base) == base then
      items[#items + 1] = {
        word = trigger, kind = "S", menu = "[Snippet]", info = body,
        user_data = { mi_snippet = body },
        dup = 1,
      }
    end
  end
  table.sort(items, function(a, b) return a.word < b.word end)
  return items
end

function M.path_complete(findstart, base)
  if findstart == 1 then
    local prefix = before_cursor()
    local token = prefix:match("[^%s\"'<>|]*$") or ""
    -- Limit automatic filesystem scans to explicit path-like tokens.
    if not token:find("/", 1, true) then return -3 end
    return #prefix - #token
  end
  local items = {}
  for _, name in ipairs(vim.fn.getcompletion(base, "file")) do
    items[#items + 1] = { word = name, menu = "[Path]" }
  end
  return items
end

function M.expand_item(item)
  local data = item.user_data
  if type(data) ~= "table" or type(data.mi_snippet) ~= "string" then return end
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  local word = item.word
  if type(word) ~= "string" or word == "" or col < #word then return end
  local line = vim.api.nvim_get_current_line()
  if line:sub(col - #word + 1, col) ~= word then return end
  vim.api.nvim_buf_set_text(0, row - 1, col - #word, row - 1, col, { "" })
  vim.api.nvim_win_set_cursor(0, { row, col - #word })
  vim.snippet.expand(data.mi_snippet)
end

function M.setup()
  vim.api.nvim_create_user_command("ReloadSnippets", snippets.reload, { desc = "Clear snippet cache" })
  vim.o.autocomplete = true
  vim.o.pumborder = "single"
  vim.o.completeopt = "menu,menuone,noselect,noinsert,popup"
  vim.o.completefunc = "v:lua.require'core.completion'.snippet_complete"
  vim.o.complete = "o,F,.,w,b,Fv:lua.require'core.completion'.path_complete"

  local group = vim.api.nvim_create_augroup("MiInsertCompletion", { clear = true })
  vim.api.nvim_create_autocmd("CompleteDone", {
    group = group,
    callback = function()
      if vim.v.event.reason == "accept" then M.expand_item(vim.v.completed_item) end
    end,
  })
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    callback = function()
      if vim.bo.buftype == "prompt" then vim.opt_local.autocomplete = false end
    end,
  })

  local function tab(direction)
    local cancel = vim.fn.pumvisible() == 1 and "<C-e>" or ""
    if vim.snippet.active({ direction = direction }) then
      return cancel .. (direction == 1
        and "<Cmd>lua vim.snippet.jump(1)<CR>"
        or "<Cmd>lua vim.snippet.jump(-1)<CR>")
    end
    return cancel .. (direction == 1 and "<Tab>" or "<S-Tab>")
  end
  vim.keymap.set({ "i", "s" }, "<Tab>", function() return tab(1) end, { expr = true })
  vim.keymap.set({ "i", "s" }, "<S-Tab>", function() return tab(-1) end, { expr = true })
  vim.keymap.set("i", "<Down>", M.down_key, { expr = true })
  vim.keymap.set("i", "<Up>", function()
    return vim.fn.pumvisible() == 1 and "<C-p>" or "<Up>"
  end, { expr = true })
  vim.keymap.set("i", "<C-o>", function()
    return vim.fn.pumvisible() == 1 and "<C-e><C-n>" or "<C-n>"
  end, { expr = true })
  vim.keymap.set("i", "<CR>", function()
    if vim.fn.pumvisible() == 0 then return "<CR>" end
    return vim.fn.complete_info({ "selected" }).selected == -1 and "<C-e><CR>" or "<C-y>"
  end, { expr = true })
end

return M
