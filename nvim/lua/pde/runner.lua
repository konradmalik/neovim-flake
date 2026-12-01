---@param winid integer
local function scroll_to_bottom(winid)
    local last_line = vim.fn.line("$", winid)
    vim.api.nvim_win_set_cursor(winid, { last_line, 0 })
end

local function is_active_win(winid) return vim.api.nvim_get_current_win() == winid end

---tries to find among current windows
---@param bufnr integer
---@return integer?
local function get_or_create_window(bufnr)
    local winnr
    local potential_wins = vim.fn.win_findbuf(bufnr) or {}
    if #potential_wins == 0 then
        winnr = vim.api.nvim_open_win(bufnr, false, {
            win = 0,
            split = "right",
            noautocmd = true,
        })
    elseif #potential_wins == 1 then
        winnr = potential_wins[1]
    else
        vim.notify("found runner_bufnr in multiple windows, shouldn't be possible", vim.log.levels.ERROR)
        return nil
    end
    return winnr
end

---@type integer? just one global buffer
local runner_bufnr
---@return integer
local function get_or_create_buffer()
    if not runner_bufnr or not vim.api.nvim_buf_is_valid(runner_bufnr) then
        -- raises on failure, never returns 0 from lua
        runner_bufnr = vim.api.nvim_create_buf(false, true)
        vim.treesitter.start(runner_bufnr, "markdown")
    end

    return runner_bufnr
end

---@class RunOpts
---@field bufnr integer? buffer to save the output it. If not provided, will use a dedicated runner's buffer.
---@field cwd string? working directory. Current if nil.

---@type vim.SystemObj?
local system_object
---@type table? identity of the latest run, output of older runs is dropped
local current_run

---Runs a given command and saves it's output in the provided buffer.
---The buffer contents will be entirely replaced.
---@param cmd string|string[] if string, runs in a shell, else runs without shell
---@param opts RunOpts optional configuration
local function run(cmd, opts)
    local bufnr = opts.bufnr
    local cwd = opts.cwd

    if system_object then
        if not system_object:is_closing() then system_object:kill(9) end
        system_object:wait()
        system_object = nil
    end

    if not bufnr then
        bufnr = get_or_create_buffer()
    elseif not vim.api.nvim_buf_is_valid(bufnr) then
        vim.notify("invalid bufnr: " .. bufnr, vim.log.levels.ERROR)
        return
    end
    get_or_create_window(bufnr)
    cwd = cwd or vim.fn.getcwd()

    if type(cmd) == "string" then cmd = { "sh", "-c", cmd } end
    local cmd_str = table.concat(cmd, " ")

    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, {
        "Command:",
        "```bash",
        cmd_str,
        "```",
        "",
        "Working dir:",
        "```bash",
        cwd,
        "```",
        "",
    })

    local this_run = {}
    current_run = this_run

    ---Appends lines to the buffer, unless a newer run has taken it over in the meantime.
    ---@param lines string[]
    local function append(lines)
        vim.schedule(function()
            if current_run ~= this_run then return end
            vim.api.nvim_buf_set_lines(bufnr, -1, -1, false, lines)
            local winid = get_or_create_window(bufnr)
            if winid and not is_active_win(winid) then scroll_to_bottom(winid) end
        end)
    end

    ---Appends a stream to the buffer line by line. A chunk can hold several lines
    ---and end mid-line, so the unfinished tail waits for the next chunk.
    ---@return fun(err: string?, data: string?)
    local function line_writer()
        local partial = ""
        return function(_, data)
            local lines = vim.split(partial .. (data or ""), "\n", { plain = true })
            -- data is nil at the end of the stream, then the tail is a line of its own
            partial = data and table.remove(lines) or ""
            if not data and lines[#lines] == "" then table.remove(lines) end
            if #lines > 0 then append(lines) end
        end
    end

    ---@param data vim.SystemCompleted
    local on_exit = function(data)
        append({ "Exit code: " .. data.code })
        if current_run == this_run then system_object = nil end
    end

    system_object = vim.system(cmd, {
        cwd = cwd,
        text = true,
        stdout = line_writer(),
        stderr = line_writer(),
    }, on_exit)
end

vim.api.nvim_create_user_command("RunnerShowBuffer", function()
    if not runner_bufnr then
        vim.notify("runner_bufnr does not exist yet", vim.log.levels.INFO)
        return
    end

    local winid = get_or_create_window(runner_bufnr)
    if not winid then return end

    vim.api.nvim_set_current_win(winid)
end, {
    desc = "Loads runner output buffer in the current window if not loaded anywhere and if buffer exists",
})

return {
    run = run,
}
