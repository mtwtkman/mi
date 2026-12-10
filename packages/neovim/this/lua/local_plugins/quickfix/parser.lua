local M = {}

function M.file(line)
  if line ~= "" then
    return { filename = line }
  end
end

function M.grep(line)
  local path, lnum, col, text = line:match("^(.-):(%d+):(%d+):(.*)$")
  if path and path ~= "" then
    return { filename = path, lnum = tonumber(lnum), col = tonumber(col), text = text }
  end
end

function M.buffer_local(line, origin_buf)
  local lnum, text = line:match("^(%d+):(.*)$")
  if lnum then
    return { bufnr = origin_buf, lnum = tonumber(lnum), text = text }
  end
end

function M.buffer(line)
  local bufnr, text = line:match("^(%d+)\t(.*)$")
  if bufnr then
    return { bufnr = tonumber(bufnr), text = text }
  end
end

function M.structured_grep(line)
  local path, lnum, col, text = line:match("^([^\t]+)\t(%d+)\t(%d+)\t(.*)$")
  if not path then return end
  local ok, decoded = pcall(vim.base64.decode, path)
  if ok then
    return { filename = decoded, lnum = tonumber(lnum), col = tonumber(col), text = text }
  end
end

return M
