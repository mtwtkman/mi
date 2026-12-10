-- Neovim's built-in command-line completion (0.13+).
vim.o.wildmenu = true
vim.o.wildmode = "noselect:lastused,full"
vim.o.wildoptions = "pum"

local group = vim.api.nvim_create_augroup("MiCmdlineCompletion", { clear = true })
vim.api.nvim_create_autocmd("CmdlineChanged", {
  group = group,
  pattern = { ":", "/", "?" },
  callback = function()
    vim.fn.wildtrigger()
  end,
})

-- Keep the arrow keys available for command-line history.
vim.keymap.set("c", "<Up>", function()
  return vim.fn.wildmenumode() == 1 and "<C-e><Up>" or "<Up>"
end, { expr = true })
vim.keymap.set("c", "<Down>", function()
  return vim.fn.wildmenumode() == 1 and "<C-e><Down>" or "<Down>"
end, { expr = true })
