local loader = require("local_plugins.snippets")
local original_stdpath = vim.fn.stdpath
local tmp = vim.fn.tempname()
vim.fn.mkdir(tmp .. "/snippets", "p")
vim.fn.stdpath = function(kind)
  if kind == "data" then return tmp end
  return original_stdpath(kind)
end
local function write(ft, content)
  vim.fn.writefile({ content }, tmp .. "/snippets/" .. ft .. ".json")
end
local function run()
  write("ruby", vim.json.encode({ dbg = "require 'debug';binding.break\\n$0" }))
  write("python", vim.json.encode({
    somethingDo = "example", pdb = "import pdb;pdb.set_trace();\\n$0",
    Something = "upper", src = "lower",
  }))
  local completion = require("core.completion")
  vim.cmd("enew")
  vim.bo.filetype = "ruby"
  local items = completion.snippet_complete(0, "db")
  assert(#items == 1 and items[1].word == "dbg")
  assert(#completion.snippet_complete(0, "") == 0)
  assert(#completion.snippet_complete(0, "unknown") == 0)
  assert(completion.snippet_complete(1, "") == -3)
  assert(items[1].user_data.mi_snippet:find("binding.break", 1, true))
  vim.bo.filetype = "python"
  items = completion.snippet_complete(0, "pd")
  assert(#items == 1 and items[1].word == "pdb")
  items = completion.snippet_complete(0, "somd")
  assert(#items == 1 and items[1].word == "somethingDo")
  assert(items[1].user_data.mi_snippet == "example")
  assert(#completion.snippet_complete(0, "dos") == 0)
  local function words(items)
    local result = {}
    for _, item in ipairs(items) do result[item.word] = true end
    return result
  end
  local matches = words(completion.snippet_complete(0, "s"))
  assert(matches.Something and matches.src and matches.somethingDo)
  matches = words(completion.snippet_complete(0, "S"))
  assert(matches.Something and not matches.src and not matches.somethingDo)
  assert(#completion.snippet_complete(0, "SO") == 0)

  -- Check real native keyword completion without other providers.
  local saved_auto, saved_complete = vim.o.autocomplete, vim.bo.complete
  vim.o.autocomplete = false
  vim.bo.complete = "."
  local captured
  vim.keymap.set("i", "<F12>", function()
    captured = words(vim.fn.complete_info({ "matches" }).matches)
  end, { buf = 0 })
  local function keyword_matches(query)
    captured = nil
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { "Something src", "" })
    vim.api.nvim_win_set_cursor(0, { 2, 0 })
    vim.api.nvim_feedkeys(vim.keycode("i" .. query .. "<C-n><F12><Esc>"), "xt", false)
    assert(captured, "Completion menu was not inspected")
    assert(vim.tbl_contains(vim.opt.completeopt:get(), "fuzzy"), "fuzzy was not restored")
    return captured
  end
  matches = keyword_matches("s")
  assert(matches.Something and matches.src, "lowercase query must ignore case")
  matches = keyword_matches("S")
  assert(matches.Something and not matches.src, "uppercase query must respect case")
  matches = keyword_matches("smth")
  assert(matches.Something, "lowercase fuzzy matching must remain available")
  vim.keymap.del("i", "<F12>", { buf = 0 })
  vim.bo.complete = saved_complete
  vim.o.autocomplete = saved_auto

  -- Inspect path candidates and verify that command-line settings are restored.
  vim.fn.writefile({}, tmp .. "/Something")
  vim.fn.writefile({}, tmp .. "/src")
  local cwd, wildignorecase = vim.fn.getcwd(), vim.o.wildignorecase
  vim.fn.chdir(tmp)
  local path_ok, path_err = pcall(function()
    matches = words(completion.path_complete(0, "./s"))
    assert(matches["./Something"] and matches["./src"])
    matches = words(completion.path_complete(0, "./S"))
    assert(matches["./Something"] and not matches["./src"])
    assert(vim.o.wildignorecase == wildignorecase)
  end)
  vim.fn.chdir(cwd)
  assert(path_ok, path_err)

  -- Exercise native command-line completion (the popup used by :edit and :cd),
  -- rather than the Insert-mode path provider tested above.
  local cmdline_dir = tmp .. "/cmdline"
  vim.fn.mkdir(cmdline_dir .. "/Something", "p")
  vim.fn.mkdir(cmdline_dir .. "/src", "p")
  local captured_cmdline, captured_case
  vim.keymap.set("c", "<F12>", function()
    captured_cmdline[vim.fn.getcmdline()] = true
    captured_case[#captured_case + 1] = vim.o.wildignorecase
    return ""
  end, { expr = true })
  vim.fn.chdir(cmdline_dir)
  local cmdline_ok, cmdline_err = pcall(function()
    local function check(command, query, insensitive, original)
      vim.o.wildignorecase = original
      captured_cmdline, captured_case = {}, {}
      local keys = ":" .. command .. " " .. query .. "<F12><Tab><F12><Tab><F12><Tab><F12><Esc>"
      vim.api.nvim_feedkeys(vim.keycode(keys), "xt", false)
      assert(captured_case[1] == insensitive, "Wrong wildignorecase for " .. command .. " " .. query)
      assert(captured_cmdline[command .. " Something/"], "Something/ not offered for " .. command .. " " .. query)
      assert(not not captured_cmdline[command .. " src/"] == insensitive,
        "Wrong src/ match for " .. command .. " " .. query)
      assert(vim.o.wildignorecase == original, "wildignorecase leaked after command-line cancellation")
    end
    for _, command in ipairs({ "edit", "cd" }) do
      check(command, "s", true, false)
      check(command, "S", false, true)
    end

    -- Use a child Neovim with RPC input for the automatic popup. feedkeys()
    -- in the parent drains typeahead synchronously and cannot model idle input.
    local config = vim.api.nvim_get_runtime_file("lua/core/cmdline_completion.lua", false)[1]
    assert(config, "Command-line completion configuration was not found")
    local child = vim.fn.jobstart({ vim.v.progpath, "--embed", "--headless", "-u", "NONE", "-i", "NONE" },
      { rpc = true })
    assert(child > 0, "Could not start Neovim for automatic completion test")
    local auto_ok, auto_err = pcall(function()
      local function rpc(code, ...)
        return vim.rpcrequest(child, "nvim_exec_lua", code, { ... })
      end
      rpc("dofile(...)", config)
      local function input(keys)
        vim.rpcrequest(child, "nvim_input", keys)
      end
      local function state()
        return rpc("return { line = vim.fn.getcmdline(), menu = vim.fn.wildmenumode(), case = vim.o.wildignorecase }")
      end
      local function check_auto(command, query, insensitive)
        rpc("vim.o.wildignorecase = ...", not insensitive)
        -- Real input triggers CmdlineChanged and wildtrigger when typeahead is empty.
        input(":" .. command .. " " .. query)
        assert(vim.wait(2000, function()
          return state().menu == 1
        end, 20), "Automatic completion did not open for " .. command .. " " .. query)
        local initial = state()
        assert(initial.line == command .. " " .. query and initial.case == insensitive)
        local selected = {}
        local previous = initial.line
        for _ = 1, 3 do
          input("<Tab>")
          vim.wait(500, function() return state().line ~= previous end, 20)
          previous = state().line
          selected[previous] = true
        end
        input("<Esc>")
        assert(vim.wait(2000, function() return state().line == "" end, 20))
        assert(state().case == (not insensitive), "Automatic completion leaked wildignorecase")
        assert(selected[command .. " Something/"], "Automatic completion omitted Something/")
        assert((not not selected[command .. " src/"]) == insensitive,
          "Automatic completion used the wrong case matching")
      end
      for _, command in ipairs({ "edit", "cd" }) do
        check_auto(command, "s", true)
        check_auto(command, "S", false)
      end
    end)
    vim.fn.jobstop(child)
    vim.fn.jobwait({ child }, 1000)
    assert(auto_ok, auto_err)
  end)
  vim.keymap.del("c", "<F12>")
  vim.fn.chdir(cwd)
  vim.o.wildignorecase = wildignorecase
  assert(cmdline_ok, cmdline_err)

  assert(vim.tbl_contains(vim.opt.completeopt:get(), "fuzzy"))
  vim.bo.filetype = "text"
  assert(#completion.snippet_complete(0, "") == 0)
  assert(completion.snippet_complete(1, "") == -3)
  assert(type(vim.fn.getcompletion("./", "file")) == "table")
  assert(vim.fn.maparg("<Tab>", "i") ~= "")
  assert(vim.fn.maparg("<Up>", "i") ~= "")
  assert(vim.fn.maparg("<Down>", "i") ~= "")
  assert(#vim.api.nvim_get_autocmds({ group = "MiInsertCompletion", event = "InsertCharPre" }) == 1)
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { "abc " })
  vim.api.nvim_win_set_cursor(0, { 1, 3 })
  assert(completion.down_key() == "<C-n>")
  vim.api.nvim_win_set_cursor(0, { 1, 0 })
  assert(completion.down_key() == "<Down>")
  assert(completion.lsp_complete(1, "") == -3)
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { [[' ]] })
  vim.api.nvim_win_set_cursor(0, { 1, 1 })
  assert(completion.lsp_complete(1, "") == -3)
  assert(vim.fn.maparg("<CR>", "i") ~= "")
  assert(vim.fn.maparg("<C-o>", "i") ~= "")
  assert(#vim.api.nvim_get_autocmds({ group = "MiInsertCompletion", event = "CompleteDone" }) == 1)
  print("Native completion smoke test passed")
  write("ruby", vim.json.encode({ new = "new" }))
  assert(loader.get("ruby").dbg)
  assert(loader.get("text") == nil)
  write("text", vim.json.encode({ test = "test" }))
  assert(loader.get("text") == nil)
  vim.cmd("ReloadSnippets")
  assert(loader.get("ruby").new == "new")
  assert(loader.get("text").test == "test")
  write("invalid", "{")
  assert(loader.get("invalid") == nil)
  write("bad", vim.json.encode({ bad = 123 }))
  assert(loader.get("bad") == nil)
end
local ok, err = pcall(run)
vim.fn.stdpath = original_stdpath
loader.reload()
vim.fn.delete(tmp, "rf")
assert(ok, err)
