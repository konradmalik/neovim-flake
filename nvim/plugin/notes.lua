vim.keymap.set("n", "<leader>nq", function()
    local path = vim.fs.joinpath(require("pde.paths").get_notes(), "notes.md")
    -- `+` opens on the last line
    vim.cmd("botright vsplit + " .. vim.fn.fnameescape(path))
end, { desc = "[notes] Open quick-notes file" })
