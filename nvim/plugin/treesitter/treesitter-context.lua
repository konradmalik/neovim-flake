local tscontext = require("treesitter-context")
tscontext.setup({
    min_window_height = 40,
    multiline_threshold = 10,
})

vim.keymap.set("n", "[c", function()
    if vim.wo.diff then
        -- the built-in: previous change
        vim.cmd.normal({ vim.v.count1 .. "[c", bang = true })
    else
        tscontext.go_to_context(vim.v.count1)
    end
end, { silent = true, desc = "Jump to context, or previous change in a diff" })
