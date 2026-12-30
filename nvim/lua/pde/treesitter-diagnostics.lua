--- language-independent query for syntax errors and missing elements
local error_query = vim.treesitter.query.parse("query", "[(ERROR)(MISSING)] @a")
local namespace = vim.api.nvim_create_namespace("treesitter.diagnostics")

---@param node TSNode
---@return string
local function create_message(node)
    local message
    if node:missing() then
        message = string.format("missing `%s`", node:type())
    else
        message = "error"
    end

    -- add context to the error using sibling and parent nodes
    local previous = node:prev_sibling()
    if previous and previous:type() ~= "ERROR" then
        local previous_type = previous:named() and previous:type() or string.format("`%s`", previous:type())
        message = message .. " after " .. previous_type
    end

    local parent = node:parent()
    if parent and parent:type() ~= "ERROR" and (previous == nil or previous:type() ~= parent:type()) then
        message = message .. " in " .. parent:type()
    end

    return message
end

---@class pde.treesitter-diagnostics
local M = {}

---Clear existing diagnostics from this namespace.
---A no-op when there are none, so calling it from DiagnosticChanged can't loop.
---@param bufnr integer
function M.clear(bufnr)
    if #vim.diagnostic.get(bufnr, { namespace = namespace }) == 0 then return end
    vim.diagnostic.reset(namespace, bufnr)
end

---Tells if any LSP client has published diagnostics for the buffer,
---assuming they cover syntax errors better than treesitter can.
---@param bufnr integer
---@return boolean
function M.lsp_has_diagnostics(bufnr)
    return vim.iter(vim.diagnostic.get(bufnr)):any(
        ---@param d vim.Diagnostic
        function(d) return vim.startswith(vim.diagnostic.get_namespace(d.namespace).name, "nvim.lsp.") end
    )
end

---Performs analysis and sets diagnostics if any
---@param bufnr integer
function M.diagnose(bufnr)
    if not vim.diagnostic.is_enabled({ bufnr = bufnr }) then return end
    -- don't diagnose special buffers
    if vim.bo[bufnr].buftype ~= "" then return end

    local parser = vim.treesitter.get_parser(bufnr, nil, { error = false })
    if not parser then return end

    local diagnostics = {}
    parser:parse(false, function(_, trees)
        -- a slow parse finishes later, the buffer may be gone by then
        if not trees or not vim.api.nvim_buf_is_valid(bufnr) then return end

        parser:for_each_tree(function(tree, ltree)
            -- only process trees containing errors
            if not tree:root():has_error() then return end

            for _, node in error_query:iter_captures(tree:root(), bufnr) do
                -- collapse nested syntax errors that occur at the exact same position
                local parent = node:parent()
                if not parent or parent:type() ~= "ERROR" or parent:range() ~= node:range() then
                    local lnum, col, end_lnum, end_col = node:range()

                    -- clamp large syntax error ranges to just the line to reduce noise
                    if end_lnum > lnum then
                        end_lnum = lnum + 1
                        end_col = 0
                    end

                    --- @type vim.Diagnostic
                    local diagnostic = {
                        source = "treesitter",
                        lnum = lnum,
                        end_lnum = end_lnum,
                        col = col,
                        end_col = end_col,
                        message = create_message(node),
                        code = string.format("%s-syntax", ltree:lang()),
                        bufnr = bufnr,
                        namespace = namespace,
                        severity = vim.diagnostic.severity.ERROR,
                    }

                    table.insert(diagnostics, diagnostic)
                end
            end
        end)
        vim.diagnostic.set(namespace, bufnr, diagnostics)
    end)
end

return M
