vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")
vim.keymap.set("n", "<leader>q", vim.diagnostic.setloclist, { desc = "Open diagnostic [Q]uickfix list" })
vim.keymap.set("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })

vim.keymap.set("n", "<F13>", "<C-w>h", { desc = "Move focus to the left window" })
vim.keymap.set("n", "<F14>", "<C-w>j", { desc = "Move focus to the lower window" })
vim.keymap.set("n", "<F15>", "<C-w>k", { desc = "Move focus to the upper window" })
vim.keymap.set("n", "<F16>", "<C-w>l", { desc = "Move focus to the right window" })
