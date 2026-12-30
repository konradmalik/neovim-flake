---@type integer? terminal buffer of the latest run
local runner_bufnr

---Shows the buffer in the runner's window, or in a new split if there is none.
---@param bufnr integer
---@return integer winid
local function show(bufnr)
    local winid = runner_bufnr and vim.fn.win_findbuf(runner_bufnr)[1]
    if not winid then return vim.api.nvim_open_win(bufnr, false, { win = 0, split = "right" }) end
    vim.api.nvim_win_set_buf(winid, bufnr)
    return winid
end

---Runs a command in a terminal, replacing the previous run.
---@param cmd string|string[] if string, runs in a shell, else runs without shell
---@param opts { cwd: string? } working directory, current if nil
local function run(cmd, opts)
    local bufnr = vim.api.nvim_create_buf(false, true)
    local winid = show(bufnr)
    -- also kills the previous command if it still runs
    if runner_bufnr and vim.api.nvim_buf_is_valid(runner_bufnr) then
        vim.api.nvim_buf_delete(runner_bufnr, { force = true })
    end
    runner_bufnr = bufnr

    vim.api.nvim_win_call(winid, function()
        vim.fn.jobstart(cmd, { term = true, cwd = opts.cwd })
        -- the window follows the output only with the cursor on the last line
        vim.cmd("normal! G")
    end)
end

vim.api.nvim_create_user_command("RunnerShowBuffer", function()
    if not runner_bufnr or not vim.api.nvim_buf_is_valid(runner_bufnr) then
        vim.notify("no runner buffer", vim.log.levels.INFO)
        return
    end
    vim.api.nvim_set_current_win(show(runner_bufnr))
end, {
    desc = "Jump to the runner's output, opening it if hidden",
})

return {
    run = run,
}
