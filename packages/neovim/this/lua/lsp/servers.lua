return {
  bashls = {
    cmd = { "bash-language-server", "--stdio" },
    filetypes = { "sh", "bash" },
  },
  clangd = {
    cmd = { "clangd", "--background-index", "--clang-tidy", "--log=verbose" },
    filetypes = { "c", "cpp" },
  },
  elmls = {
    cmd = { "npx", "elm-language-server" },
    filetypes = { "elm" },
    root_markers = { "elm.json" },
  },
  html = {
    cmd = { "npx", "vscode-html-language-server", "--stdio" },
    filetypes = { "html", "templ" },
    init_options = {
      configurationSection = { "html", "css", "javascript" },
      embeddedLanguages = {
        css = true,
        javascript = true
      },
      provideFormatter = true,
    },
  },
  lua_ls = {
    cmd = { "lua-language-server" },
    filetypes = { "lua" },
    settings = {
      Lua = {
        diagnostics = {
          globals = {"vim"},
        },
        workspace = {
          library = vim.api.nvim_get_runtime_file("", true),
          checkThirdParty = false,
        },
        telemetry = {
          enable = false,
        },
      },
    },
  },
  zuban = {
    cmd = { "zuban", "server" },
    filetypes = { "python" },
    settings = {
      analysis = {
        autoSearchPaths = true,
        diagnosticNode = "openFilesOnly",
        useLibraryCodeForTypes = true,
      },
    },
  },
  rubocop = {
    cmd = { "bundle", "exec", "rubocop", "--lsp" },
    filetypes = { "ruby" },
    root_markers = { ".git", "Gemfile" },
    workspace_required = true,
  },
  ruby_lsp = {
    cmd = { "bundle", "exec", "ruby-lsp" },
    filetypes = { "ruby", "eruby" },
    init_options = {
      formatter = "auto"
    },
  },
  rust_analyzer = {
    cmd = { "rust-analyzer" },
    root_markers = { "Cargo.toml" },
    filetypes = { "rust" },
  },
  ts_ls = {
    cmd = { "npx", "typescript-language-server", "--stdio" },
    filetypes = {
      "javascript",
      "javascriptreact",
      "javascript.jsx",
      "typescript",
      "typescript.tsx",
      "typescriptreact",
    },
    root_markers = { "tsconfig.json", "package.json" },
  },
}
