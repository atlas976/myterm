vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")
vim.keymap.set("n", "<leader>q", vim.diagnostic.setloclist, { desc = "Open diagnostic [Q]uickfix list" })
vim.keymap.set("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })

-- Remove Neovim's default LSP shortcuts for code actions, rename, and code lens.
pcall(vim.keymap.del, "n", "gra")
pcall(vim.keymap.del, "x", "gra")
pcall(vim.keymap.del, "n", "grn")
pcall(vim.keymap.del, "n", "grx")

pcall(vim.keymap.del, "n", "gcc")
vim.keymap.set({ "n", "x", "o" }, "gc", "<Nop>")
vim.keymap.set({ "n", "x", "o" }, "g'", "<Nop>")
vim.keymap.set({ "n", "x", "o" }, "g`", "<Nop>")

vim.keymap.set({ "n", "x" }, "gt", "<Nop>")
vim.keymap.set({ "n", "x" }, "gT", "<Nop>")
vim.keymap.set({ "n", "x" }, "g%", "<Nop>")
vim.keymap.set({ "n", "x" }, "g,", "<Nop>")
vim.keymap.set({ "n", "x" }, "g;", "<Nop>")
vim.keymap.set({ "n", "x" }, "g[", "<Nop>")
vim.keymap.set({ "n", "x" }, "g]", "<Nop>")

vim.keymap.set("n", "<F13>", "<C-w>h", { desc = "Move focus to the left window" })
vim.keymap.set("n", "<F14>", "<C-w>j", { desc = "Move focus to the lower window" })
vim.keymap.set("n", "<F15>", "<C-w>k", { desc = "Move focus to the upper window" })
vim.keymap.set("n", "<F16>", "<C-w>l", { desc = "Move focus to the right window" })
