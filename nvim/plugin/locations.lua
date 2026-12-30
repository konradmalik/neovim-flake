---@param kind "file"|"line"|"pos"
local function copy_location(kind)
    local buf = vim.api.nvim_get_current_buf()
    local win = vim.api.nvim_get_current_win()

    local file = vim.api.nvim_buf_get_name(buf)
    if file == "" then return end

    local relpath = vim.fn.fnamemodify(file, ":.")
    local cursor = vim.api.nvim_win_get_cursor(win)

    local line = cursor[1]
    -- col should be 1-based
    local col = cursor[2] + 1

    local text
    if kind == "file" then
        text = relpath
    elseif kind == "line" then
        -- the same line twice outside of visual mode
        local first, last = vim.fn.line("v"), line
        if first > last then
            first, last = last, first
        end
        text = string.format("%s:%d", relpath, first)
        if last > first then text = text .. "-" .. last end
    -- 'pos' (default)
    else
        text = string.format("%s:%d:%d", relpath, line, col)
    end

    -- System clipboard
    vim.fn.setreg("+", text)
    -- unnamed register (nice UX)
    vim.fn.setreg('"', text)

    vim.notify("Copied: " .. text, vim.log.levels.INFO)
end

vim.keymap.set("n", "<leader>cf", function() copy_location("file") end, {
    desc = "[c]opy [f]ilepath to clipboard",
})

vim.keymap.set({ "n", "x" }, "<leader>cl", function() copy_location("line") end, {
    desc = "[c]opy filepath:[l]ine(s) to clipboard",
})

vim.keymap.set("n", "<leader>cp", function() copy_location("pos") end, {
    desc = "[c]opy filepath:line:col [p]osition to clipboard",
})
