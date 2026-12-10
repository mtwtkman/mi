# Local plugins

Keep self-contained features under `lua/local_plugins/`, separate from external
packages declared in `lua/plugins.lua`.

- Small features can use a single module (e.g. `window_wrap.lua`).
- Larger features expose their public functions through `<name>/init.lua`.
  Implementation modules remain internal; callers should require the public name.
- Keep public entry points lightweight; require expensive implementation modules
  on demand. Lua caches modules after the first successful require.
- Global user keymaps and commands remain in `core/keymaps.lua` and
  `core/commands.lua`.
- Filetype-specific extensions belong in `after/ftplugin/<filetype>.lua`
  when extending a built-in ftplugin, with buffer-local mappings and appropriate
  cleanup through `b:undo_ftplugin`. Use an explicit buffer number when attaching.
- A future directory manager can expose `local_plugins.dir_manager.attach(bufnr)`
  and be called from the directory ftplugin; it does not need startup registration.
- Do not auto-discover or eagerly load every local module. Do not register these
  modules with vim.pack.

Keep existing feature tests under `packages/neovim/tests/`.
