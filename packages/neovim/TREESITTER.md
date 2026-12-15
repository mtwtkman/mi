# Tree-sitter text objects

Neovim supplies the runtime. `ts-install` supplies additional parsers;
the pinned `nvim-treesitter-textobjects` main branch supplies selection logic
and language-specific textobjects queries. The separate `nvim-treesitter`
parser-manager plugin is not needed.

Install additional grammars outside Neovim:

```sh
ts-install python https://github.com/tree-sitter/tree-sitter-python
ts-install rust https://github.com/tree-sitter/tree-sitter-rust
ts-install haskell https://github.com/tree-sitter/tree-sitter-haskell
ts-install ls
ts-install
```

Bundled parsers (such as Lua) need no installation. Restart Neovim after
replacing a parser. The parser and the plugin's queries must agree on the
grammar version; if a query fails, inspect `:checkhealth vim.treesitter`
and the grammar revision. The installer checks the parser against Neovim
when the executable is available, not the compatibility of every query.

| Object | Around | Inner |
| --- | --- | --- |
| Function | af | if |
| Class | ac | ic |
| Parameter/argument | aa | ia |
| Loop | al | il |

Use in Visual or Operator-pending mode, e.g. `vaf`, `yif`, `dia`.
Availability depends on the language's textobjects queries. No lookahead
to an unrelated object is enabled. Existing native text objects remain
available; filetype-local mappings can take precedence. The existing Vim
syntax configuration is unchanged, but Tree-sitter highlighting is disabled.
