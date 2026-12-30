local opts_with_desc = function(desc) return { desc = "[GitConflict] " .. desc } end

local choices = {
    { name = "Ours", key = "o", fn = "buf_conflict_choose_current", desc = "Choose ours (current/HEAD/LOCAL)" },
    { name = "Theirs", key = "t", fn = "buf_conflict_choose_incoming", desc = "Choose theirs (incoming/REMOTE)" },
    { name = "Both", key = "b", fn = "buf_conflict_choose_both", desc = "Choose both" },
    { name = "None", key = "n", fn = "buf_conflict_choose_none", desc = "Choose none" },
}

vim.keymap.set("n", "]x", require("git-conflict.commands").buf_next_conflict, opts_with_desc("Next Conflict"))
vim.keymap.set("n", "[x", require("git-conflict.commands").buf_prev_conflict, opts_with_desc("Previous Conflict"))
vim.keymap.set(
    "n",
    "<leader>xq",
    require("git-conflict.commands").send_conflicts_to_qf,
    opts_with_desc("Send repo conflicts to QF")
)

vim.api.nvim_create_autocmd("User", {
    group = vim.api.nvim_create_augroup("OnGitConflict", { clear = true }),
    pattern = "GitConflict",
    callback = function(args)
        local buf = args.data.buf
        for _, choice in ipairs(choices) do
            local function choose() require("git-conflict.commands")[choice.fn](buf) end
            local opts = opts_with_desc(choice.desc)
            vim.api.nvim_buf_create_user_command(buf, "ConflictChoose" .. choice.name, choose, opts)
            opts.buffer = buf
            vim.keymap.set("n", "<localleader>c" .. choice.key, choose, opts)
        end
    end,
})
