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

-- Keep native text objects (iw, ip, ib, etc.) intact. No parser is started here.
for key, capture in pairs({
  af = "@function.outer", ["if"] = "@function.inner",
  ac = "@class.outer", ic = "@class.inner",
  aa = "@parameter.outer", ia = "@parameter.inner",
  al = "@loop.outer", il = "@loop.inner",
}) do
  vim.keymap.set({ "x", "o" }, key, function()
    local ok, err = pcall(require("nvim-treesitter-textobjects.select").select_textobject,
      capture, "textobjects")
    if not ok then
      vim.notify("Tree-sitter text object: " .. tostring(err), vim.log.levels.WARN)
    end
  end, { silent = true, desc = "Tree-sitter " .. capture })
end
