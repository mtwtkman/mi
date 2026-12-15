local function github(repo, version)
  return { src = "https://github.com/" .. repo, name = repo:match("[^/]+$"), version = version }
end

-- haskell-tools is a filetype plugin with its own lazy initialization.
-- Configure it before making its ftplugins available.
vim.g.haskell_tools = {
  hls = {
    on_attach = function(client, bufnr, ht)
      vim.keymap.set("n", "<space>hs", ht.hoogle.hoogle_signature, { silent = true, buf = bufnr })
      vim.keymap.set("n", "<space>E", ht.lsp.buf_eval_all, { silent = true, buf = bufnr })
      return require("lsp.config").make_default().on_attach(client, bufnr)
    end,
  },
}

vim.pack.add({
  github("lewis6991/gitsigns.nvim"),
  github("dlyongemallo/diffview-plus.nvim"),
  github("NeogitOrg/neogit"),
  github("linrongbin16/gitlinker.nvim"),
  github("mrcjkb/haskell-tools.nvim", vim.version.range("^11")),
  github("nvim-treesitter/nvim-treesitter-textobjects", "main"),
})

require("gitsigns").setup({
  on_attach = function(bufnr)
    local gs = package.loaded.gitsigns
    local function map(mode, l, r, opts)
      opts = opts or {}
      opts.buf = bufnr
      vim.keymap.set(mode, l, r, opts)
    end

    map("n", "]c", function()
      if vim.wo.diff then return "]c" end
      vim.schedule(gs.next_hunk)
      return "<Ignore>"
    end, { expr=true })

    map("n", "[c", function()
      if vim.wo.diff then return "[c" end
      vim.schedule(gs.prev_hunk)
      return "<Ignore>"
    end, { expr=true })

    map({"n", "v"}, "<leader>hs", ":Gitsigns stage_hunk<CR>")
    map({"n", "v"}, "<leader>hr", ":Gitsigns reset_hunk<CR>")
    map("n", "<leader>hS", gs.stage_buffer)
    map("n", "<leader>hu", gs.undo_stage_hunk)
    map("n", "<leader>hR", gs.reset_buffer)
    map("n", "<leader>hp", gs.preview_hunk)
    map("n", "<leader>hP", gs.preview_hunk_inline)
    map("n", "<leader>hb", function() gs.blame_line({ full=true }) end)
    map("n", "<leader>tb", gs.toggle_current_line_blame)
    map("n", "<leader>hd", gs.diffthis)
    map("n", "<leader>hD", function() gs.diffthis("~") end)
    map("n", "<leader>td", gs.toggle_deleted)
    map({"o", "x"}, "ih", ":<C-u>Gitsigns select_hunk<CR>")
  end,
  preview_config = {
    border = { "╭", "─" ,"╮", "│", "╯", "─", "╰", "│" },
  },
})

require("diffview").setup({
  use_icons = false,
  keymaps = {
    view = {
      { "n", "q", require("diffview.actions").close, { silent = true } },
    },
  },
})

require("neogit").setup({
  integrations = {
    diffview = true,
  },
})

-- Parsing is requested by text objects, not by a highlighter.
require("nvim-treesitter-textobjects").setup({
  select = { lookahead = false, lookbehind = false },
})
