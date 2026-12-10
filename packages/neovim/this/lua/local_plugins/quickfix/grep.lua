-- Executed by nvim --headless -l; no extra runtime dependency.
local function decode(value)
  if value.text ~= nil then return value.text end
  return vim.base64.decode(value.bytes)
end

local function display(value)
  return (value:gsub("[\r\n\t]", { ["\r"] = "\\r", ["\n"] = "\\n", ["\t"] = "\\t" }))
end

if arg[1] == "preview" then
  local path = vim.base64.decode(arg[2])
  local line = tonumber(arg[3]) or 1
  local file = io.open(path, "r")
  if file then
    local n = 0
    for text in file:lines() do
      n = n + 1
      if n >= math.max(1, line - 100) and n <= line + 100 then
        io.write(n == line and "\27[1;4m" or "", n, ": ", text, n == line and "\27[0m\n" or "\n")
      end
      if n > line + 100 then break end
    end
    file:close()
  end
  return
end

local query = arg[2] or ""
if query == "" then return end
local pending = ""
local function emit(line)
  local event = vim.json.decode(line)
  if event.type ~= "match" then return end
  local data = event.data
  local path = decode(data.path)
  local text = decode(data.lines):gsub("\r?\n$", "")
  local col = data.submatches[1] and data.submatches[1].start + 1 or 1
  io.write(vim.base64.encode(path), "\t", data.line_number, "\t", col, "\t",
    display(path), ":", data.line_number, ":", col, ":", display(text), "\n")
  io.flush()
end
local proc = vim.system({ "rg", "--no-config", "--json", "--smart-case", "--", query, "." }, {
  stdout = function(err, chunk)
    if err or not chunk then return end
    pending = pending .. chunk
    while true do
      local pos = pending:find("\n", 1, true)
      if not pos then break end
      emit(pending:sub(1, pos - 1))
      pending = pending:sub(pos + 1)
    end
  end,
})
local result = proc:wait()
if pending ~= "" then emit(pending) end
if result.code > 1 then
  io.stderr:write(result.stderr or "")
  vim.cmd("cquit " .. result.code)
end
