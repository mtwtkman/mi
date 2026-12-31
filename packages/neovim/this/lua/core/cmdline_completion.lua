-- Neovim's built-in command-line completion (0.13+).
vim.o.wildmenu = true
vim.o.wildmode = "noselect:lastused,full"
vim.o.wildoptions = "pum"

local group = vim.api.nvim_create_augroup("MiCmdlineCompletion", { clear = true })

-- 'ignorecase'/'smartcase' do not control native filename expansion.
-- 'wildignorecase' is global, so scope it to the current command line and
-- restore the previous value even when the command line is cancelled.
local saved_wildignorecase = {}
local path_types = { file = true, dir = true, file_in_path = true, dir_in_path = true }

vim.api.nvim_create_autocmd("CmdlineEnter", {
  group = group,
  pattern = ":",
  callback = function()
    saved_wildignorecase[vim.v.event.cmdlevel] = vim.o.wildignorecase
  end,
})

vim.api.nvim_create_autocmd("CmdlineLeave", {
  group = group,
  pattern = ":",
  callback = function()
    local level = vim.v.event.cmdlevel
    local saved = saved_wildignorecase[level]
    if saved ~= nil then
      vim.o.wildignorecase = saved
      saved_wildignorecase[level] = nil
    end
  end,
})
vim.api.nvim_create_autocmd("CmdlineChanged", {
  group = group,
  pattern = { ":", "/", "?" },
  callback = function()
    if vim.fn.getcmdtype() == ":" then
      local saved = saved_wildignorecase[vim.v.event.cmdlevel]
      if path_types[vim.fn.getcmdcompltype()] then
        -- getcmdcomplpat() returns the completion argument, not the
        -- command itself, so uppercase command names do not affect it.
        local pattern = vim.fn.getcmdcomplpat()
        local after_cursor = #vim.fn.getcmdline() - vim.fn.getcmdpos() + 1
        if after_cursor > 0 then pattern = pattern:sub(1, -after_cursor - 1) end
        vim.o.wildignorecase = vim.fn.tolower(pattern) == pattern
      elseif saved ~= nil then
        vim.o.wildignorecase = saved
      end
    end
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
