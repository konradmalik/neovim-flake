if vim.b.did_qf_ftplugin then return end

local is_locationlist = function()
    local info = vim.fn.getwininfo(vim.fn.win_getid())[1]
    return info["loclist"] == 1 and info["quickfix"] == 1
end

-- the current line, or all selected ones in visual mode
local del_items = function()
    local loclist = is_locationlist()
    local what = { items = 0, title = 0 }
    local list = loclist and vim.fn.getloclist(0, what) or vim.fn.getqflist(what)
    if #list.items == 0 then return end

    local first, last = vim.fn.line("v"), vim.fn.line(".")
    if first > last then
        first, last = last, first
    end
    if vim.fn.mode() ~= "n" then vim.cmd("normal! \27") end

    for _ = first, last do
        table.remove(list.items, first)
    end
    -- a new list rather than a replaced one, so that `u` brings the entries back
    local new = { items = list.items, title = list.title }
    if loclist then
        vim.fn.setloclist(0, {}, " ", new)
    else
        vim.fn.setqflist({}, " ", new)
    end

    vim.api.nvim_win_set_cursor(0, { math.max(math.min(first, #list.items), 1), 0 })
end

local older_list = function()
    if is_locationlist() then
        vim.cmd("lolder")
    else
        vim.cmd("colder")
    end
end

local newer_list = function()
    if is_locationlist() then
        vim.cmd("lnewer")
    else
        vim.cmd("cnewer")
    end
end

local function opts_with_desc(desc) return { silent = true, buffer = true, desc = desc } end
vim.keymap.set("n", "dd", del_items, opts_with_desc("Remove entry from the list"))
vim.keymap.set("x", "d", del_items, opts_with_desc("Remove selected entries from the list"))
vim.keymap.set("n", "u", older_list, opts_with_desc("Go to older list"))
vim.keymap.set("n", "<C-r>", newer_list, opts_with_desc("Go to newer list"))

vim.b.did_qf_ftplugin = true
