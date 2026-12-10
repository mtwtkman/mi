local M = {}
local function github(repo, version)
  return { src = "https://github.com/" .. repo, name = repo:match("[^/]+$"), version = version }
end

local startup = {
  github("lewis6991/gitsigns.nvim"),
  github("dlyongemallo/diffview-plus.nvim"),
  github("NeogitOrg/neogit"),
  github("linrongbin16/gitlinker.nvim"),
}
local haskell = github("mrcjkb/haskell-tools.nvim", vim.version.range("^11"))

function M.cleanup_candidates(installed)
  local declared = { [haskell.name] = true }
  for _, spec in ipairs(startup) do
    declared[spec.name] = true
  end
  local removable, active = {}, {}
  for _, plugin in ipairs(installed) do
    local name = plugin.spec.name
    if not declared[name] then
      local list = plugin.active and active or removable
      list[#list + 1] = name
    end
  end
  table.sort(removable)
  table.sort(active)
  return removable, active
end

function M.cleanup(skip_confirm)
  local removable, active = M.cleanup_candidates(vim.pack.get(nil, { info = false }))
  if #active > 0 then
    vim.notify("Restart Neovim before removing active packages: " .. table.concat(active, ", "), vim.log.levels.WARN)
  end
  if #removable == 0 then
    print("No unused inactive packages to remove.")
    return
  end
  if not skip_confirm and vim.fn.confirm(
    "Remove unused packages?\n" .. table.concat(removable, "\n"), "&Yes\n&No", 2
  ) ~= 1 then
    print("Package cleanup cancelled.")
    return
  end
  vim.pack.del(removable)
end

vim.pack.add(startup)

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

vim.api.nvim_create_autocmd({ "FileType" }, {
  pattern = { "haskell", "lhaskell", "cabal", "cabalproject" },
  callback = function()
    if (vim.g.haskell_tools ~= nil) then
      return
    end
    vim.pack.add({ haskell })
    local lsp_config = require("lsp.config").make_default()
    vim.g.haskell_tools = {
      hls = {
        on_attach = function(client, bufnr, ht)
          vim.keymap.set("n", "<space>hs", ht.hoogle.hoogle_signature, { silent = true })
          vim.keymap.set("n", "<space>E", ht.lsp.buf_eval_all, { silent = true })
          return lsp_config.on_attach(client, bufnr)
        end,
      },
    }
    vim.cmd("edit") -- hacky
  end,
})

return M
