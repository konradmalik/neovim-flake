local autocmd_group = vim.api.nvim_create_augroup("editor.treesitter", { clear = true })

vim.api.nvim_create_autocmd({ "FileType", "TextChanged", "InsertLeave", "DiagnosticChanged" }, {
    desc = "treesitter diagnostics",
    group = autocmd_group,
    callback = function(args)
        if vim.b[args.buf].treesitter_diagnostics_disable then return end

        local diag = require("pde.treesitter-diagnostics")
        -- only clients that actually report diagnostics replace these, not just any attached one
        if diag.lsp_has_diagnostics(args.buf) then
            diag.clear(args.buf)
        -- diagnose itself fires DiagnosticChanged
        elseif args.event ~= "DiagnosticChanged" then
            diag.diagnose(args.buf)
        end
    end,
})
