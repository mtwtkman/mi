local completion = require("core.completion")
vim.cmd("enew")
vim.bo.filetype = "ruby"
local items = completion.snippet_complete(0, "db")
assert(#items == 1 and items[1].word == "dbg")
assert(items[1].user_data.mi_snippet:find("binding.break", 1, true))
vim.bo.filetype = "python"
items = completion.snippet_complete(0, "pd")
assert(#items == 1 and items[1].word == "pdb")
vim.bo.filetype = "text"
assert(#completion.snippet_complete(0, "") == 0)
assert(completion.snippet_complete(1, "") == -3)
assert(type(vim.fn.getcompletion("./", "file")) == "table")
assert(vim.fn.maparg("<Tab>", "i") ~= "")
assert(vim.fn.maparg("<CR>", "i") ~= "")
assert(vim.fn.maparg("<C-o>", "i") ~= "")
assert(#vim.api.nvim_get_autocmds({ group = "MiInsertCompletion", event = "CompleteDone" }) == 1)
print("Native completion smoke test passed")
