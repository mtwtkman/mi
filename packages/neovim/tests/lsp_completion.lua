-- Exercise idle autocomplete and real insert mappings in a UI-attached child.
local dir = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h")
local child = vim.fn.jobstart({ vim.v.progpath, "--embed", "-u", "NONE", "-i", "NONE" }, { rpc = true })
local function rpc(method, ...)
  return vim.rpcrequest(child, "nvim_" .. method, ...)
end
local function lua(code, ...)
  return rpc("exec_lua", code, { ... })
end

local function run()
  rpc("ui_attach", 80, 24, { rgb = true })
  lua([[
    vim.opt.runtimepath:prepend(...)
    require("core.options")
    require("core.completion").setup()
    vim.o.pumheight = 4
    local config = require("lsp.config").make_default()
    config.name = "fixture"
    config.cmd = { "python3", select(2, ...) }
    assert(vim.lsp.start(config))
  ]], dir .. "/../this", dir .. "/completion_server.py")
  assert(vim.wait(5000, function()
    return lua([[return vim.bo.omnifunc:find("lsp_complete") ~= nil]])
  end))

  local function input(key, line, index)
    rpc("input", key)
    local state
    local ok = vim.wait(2000, function()
      state = lua([[
        local c = vim.fn.complete_info()
        return { line = vim.api.nvim_get_current_line(), count = #c.items,
          selected = c.selected, visible = c.pum_visible, options = vim.o.completeopt }
      ]])
      if state.line ~= line then return false end
      if not index then return state.visible == 0 end
      return state.visible == 1 and state.count == 10 and state.selected == index
    end, 10)
    assert(ok, key .. " expected " .. line .. " at " .. tostring(index) .. ", got " .. vim.inspect(state))
  end

  -- Only the first three labels match by prefix. Extending the query with
  -- the menu open makes native navigation recheck the remaining matches.
  input("ites", "tes", -1)
  input("t", "test", -1)
  local words = lua([[return vim.tbl_map(function(i) return i.word end, vim.fn.complete_info().items)]])
  for i = 1, 10 do input("<C-n>", words[i], i - 1) end
  assert(vim.wait(1000, function()
    return lua([[
      local p = vim.fn.pum_getpos()
      local row = {}
      for col = 1, 80 do row[col] = vim.fn.screenstring(p.row + p.height + 1, col) end
      return p.height == 4 and table.concat(row):find(..., 1, true) ~= nil
    ]], words[10])
  end))
  for i = 9, 4, -1 do input("<C-p>", words[i], i - 1) end
  input("<CR>", words[4])
  input("!", words[4] .. "!")
end

local ok, err = pcall(run)
vim.fn.jobstop(child)
assert(ok, err)
