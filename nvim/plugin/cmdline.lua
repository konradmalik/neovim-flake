-- see :h cmdline-autocompletion
vim.o.wildmode = "noselect:lastused,full"

vim.api.nvim_create_autocmd("CmdlineChanged", {
    group = vim.api.nvim_create_augroup("pde-cmdline-autocompletion", { clear = true }),
    pattern = { ":", "/", "?" },
    callback = function() vim.fn.wildtrigger() end,
    desc = "Complete the command-line as you type",
})

-- the popup would take these over, keep them for history
vim.keymap.set("c", "<Up>", function() return vim.fn.wildmenumode() == 1 and "<C-e><Up>" or "<Up>" end, {
    expr = true,
    desc = "History back, also while completing",
})
vim.keymap.set("c", "<Down>", function() return vim.fn.wildmenumode() == 1 and "<C-e><Down>" or "<Down>" end, {
    expr = true,
    desc = "History forward, also while completing",
})
