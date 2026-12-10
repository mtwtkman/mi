-- Public entry points. Load finder internals only on first use.
local M = {}

for _, name in ipairs({
  "find_files",
  "find_recent_buffers",
  "buffer_search",
  "live_grep",
}) do
  M[name] = function(...)
    return require("local_plugins.quickfix.app.finder")[name](...)
  end
end

return M
