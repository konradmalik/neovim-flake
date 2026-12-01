vim.o.wildmode = "noselect:lastused,full"

local cmd = { "fd", "--type", "file", "--hidden", "--exclude", ".git" }

---@type string[]? files for the current cmdline, completion asks on every keypress
local cached

vim.api.nvim_create_autocmd("CmdlineEnter", {
    group = vim.api.nvim_create_augroup("pde-find", { clear = true }),
    -- not on CmdlineLeave: :find itself runs after it and can reuse the list it completed from
    callback = function() cached = nil end,
    desc = "Forget the file list of the previous cmdline",
})

---@return string[]
local function candidates()
    if not cached then
        local res = vim.system(cmd, { text = true }):wait()
        cached = res.code == 0 and vim.split(res.stdout, "\n", { trimempty = true }) or {}
    end
    return cached
end

function _G.fuzzy_findfunc(cmdarg, _)
    local files = candidates()
    if cmdarg == "" then return files end
    return vim.fn.matchfuzzy(files, cmdarg)
end

vim.o.findfunc = "v:lua.fuzzy_findfunc"
