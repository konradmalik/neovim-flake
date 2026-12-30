-- based on https://github.com/folke/snacks.nvim/blob/main/lua/snacks/rename.lua
local timeout_ms = 2000

---@class pde.lsp.rename
local M = {}

---@param path string
local function realpath(path) return vim.fs.normalize(vim.uv.fs_realpath(path) or path) end

--- Renames the file and lets LSP clients know about it
---@param from string
---@param to string
local function rename(from, to)
    -- checked before any client edits other files for a rename that won't happen
    if vim.uv.fs_stat(to) then
        vim.notify(to .. " already exists", vim.log.levels.ERROR)
        return
    end

    local changes = {
        files = {
            {
                oldUri = vim.uri.from_fname(from),
                newUri = vim.uri.from_fname(to),
            },
        },
    }

    local clients = vim.lsp.get_clients()
    for _, client in ipairs(clients) do
        if client:supports_method("workspace/willRenameFiles") then
            local resp = client:request_sync("workspace/willRenameFiles", changes, timeout_ms, 0)
            if resp and resp.result ~= nil then
                vim.lsp.util.apply_workspace_edit(resp.result, client.offset_encoding)
            end
        end
    end

    -- also moves the buffer and the undofile, writing unsaved changes to the new file
    local ok, err = pcall(vim.lsp.util.rename, from, to)
    if not ok then vim.notify("rename failed: " .. err, vim.log.levels.ERROR) end
    -- some failures are only notified about, not raised
    if not vim.uv.fs_stat(to) then return end

    for _, client in ipairs(clients) do
        if client:supports_method("workspace/didRenameFiles") then
            client:notify("workspace/didRenameFiles", changes)
        end
    end
end

-- Prompt for the new filename,
-- do the rename, and trigger LSP handlers
function M.rename_file()
    local old = realpath(vim.api.nvim_buf_get_name(0))
    local root = realpath(vim.uv.cwd() or ".")

    if old:find(root, 1, true) ~= 1 then root = vim.fs.dirname(old) end

    local extra = old:sub(#root + 2)

    vim.ui.input({
        prompt = "New File Name: ",
        default = extra,
        completion = "file",
    }, function(new)
        if not new or new == "" or new == extra then return end
        rename(old, vim.fs.normalize(vim.fs.joinpath(root, new)))
    end)
end

return M
