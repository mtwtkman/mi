local M = {}
local cache = {}

function M.get(filetype)
  if not filetype:match("^[%w_.-]+$") or filetype == "." or filetype == ".." then return nil end
  if cache[filetype] ~= nil then return cache[filetype] or nil end

  local path = vim.fs.joinpath(vim.fn.stdpath("data"), "snippets", filetype .. ".json")
  local file = io.open(path, "r")
  if not file then
    cache[filetype] = false
    return nil
  end
  local raw = file:read("*a")
  file:close()
  local ok, decoded = pcall(vim.json.decode, raw)
  local valid = ok and type(decoded) == "table" and not vim.islist(decoded)
  if valid then
    for trigger, body in pairs(decoded) do
      if type(trigger) ~= "string" or not trigger:match("^[%w_]+$") or type(body) ~= "string" then
        valid = false
        break
      end
    end
  end
  if not valid then
    cache[filetype] = false
    vim.schedule(function()
      vim.notify("Invalid snippet definitions: " .. path, vim.log.levels.WARN)
    end)
    return nil
  end
  cache[filetype] = decoded
  return decoded
end

function M.reload()
  cache = {}
end

return M
