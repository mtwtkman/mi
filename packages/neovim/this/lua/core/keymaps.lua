local terminal = require("core.terminal")
local neogit = require("neogit")
local finder = require("local_plugins.finder")

vim.keymap.set("n", "<ESC><ESC>", ":<C-u>nohlsearch<CR>", { silent = true })
vim.keymap.set("n", "<leader>cf", ":CopyCurrentFileRelativePath<CR>", { silent = true })
vim.keymap.set("n", "<leader>cd", ":CopyCurrentFileRelativePath!<CR>", { silent = true })
vim.keymap.set("n", "<leader>cF", ":CopyCurrentFileAbsolutePath<CR>", { silent = true })
vim.keymap.set("n", "<leader>cD", ":CopyCurrentFileAbsolutePath!<CR>", { silent = true })
vim.keymap.set("n", "j", "gj", { silent = true })
vim.keymap.set("n", "k", "gk", { silent = true })
vim.keymap.set("v", "v", "$h", { silent = true })
vim.keymap.set("n", "<C-j>", "<C-w><C-j>", { silent = true })
vim.keymap.set("n", "<C-k>", "<C-w><C-k>", { silent = true })
vim.keymap.set("n", "<C-h>", "<C-w><C-h>", { silent = true })
vim.keymap.set("n", "<C-l>", "<C-w><C-l>", { silent = true })
vim.keymap.set("n", "<C-q>", function()
  local ns = vim.api.nvim_create_namespace("nvim.multicursor")
  vim.api.nvim_buf_clear_namespace(0, ns, 0, -1)
end, { silent = true, desc = "Clear multicursors" })
vim.keymap.set("n", "<leader>tt", ":tabe<CR>:terminal<CR>", { silent = true })
vim.keymap.set("n", "<leader>tv", ":vsp<CR>:terminal<CR>", { silent = true })
vim.keymap.set("n", "<leader>ts", ":botright split<CR>:terminal<CR>", { silent = true })
vim.keymap.set("n", "<leader>n", function() terminal.open_within_current_dir("20split", "ls -la") end, { silent = true })
vim.keymap.set("n", "<C-\\>", terminal.toggle, { silent = true })
vim.keymap.set("n", "<leader>wh", ":ResizeWindowHorizontal<space>")
vim.keymap.set("n", "<leader>wv", ":ResizeWindowVertical<space>")
vim.keymap.set("n", "<leader>gw", function() finder.live_grep(vim.fn.expand("<cword>")) end, { silent = true })
vim.keymap.set("n", "<Leader>gg", finder.live_grep, { silent = true })
vim.keymap.set("n", "<leader>b", finder.find_recent_buffers, { silent = true })
vim.keymap.set("n", "<leader>/", finder.buffer_search, { silent = true })
vim.keymap.set("n", "<leader>o", finder.find_files, { silent = true })
vim.keymap.set("n", "<leader>gc", neogit.open, { silent = true })
vim.keymap.set("n", "<C-w>h", function() require("local_plugins.window_wrap").wrap_wincmd("h") end, { silent = true })
vim.keymap.set("n", "<C-w>j", function() require("local_plugins.window_wrap").wrap_wincmd("j") end, { silent = true })
vim.keymap.set("n", "<C-w>k", function() require("local_plugins.window_wrap").wrap_wincmd("k") end, { silent = true })
vim.keymap.set("n", "<C-w>l", function() require("local_plugins.window_wrap").wrap_wincmd("l") end, { silent = true })

local function move_window(dir)
  local src = vim.fn.winnr()
  local dst = vim.fn.winnr(dir)

  if src ~= dst then
    vim.fn.win_splitmove(src, dst, {
      vertical = dir == "h" or dir == "l",
      rightbelow = dir == "j" or dir == "l",
    })
  else
    vim.cmd("wincmd " .. dir:upper())
  end
end

for _, dir in ipairs({ "h", "j", "k", "l" }) do
  vim.keymap.set("n", "<C-w>" .. dir:upper(), function()
    move_window(dir)
  end, { silent = true, desc = "Move window " .. dir })
end

-- Indentation-based objects are loaded only when invoked.
for _, key in ipairs({ "ii", "ai" }) do
  vim.keymap.set({ "x", "o" }, key, function()
    require("local_plugins.indent_scope").select(key == "ai")
  end, { silent = true, desc = key == "ii" and "Inner indent scope" or "Around indent scope" })
end
for _, key in ipairs({ "[i", "]i" }) do
  vim.keymap.set({ "n", "x" }, key, function()
    require("local_plugins.indent_scope").move(key == "[i")
  end, { silent = true, desc = key == "[i" and "Indent scope start" or "Indent scope end" })
end
