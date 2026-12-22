-- Small, plugin-free defaults.
vim.g.mapleader = " "

local o = vim.opt
o.termguicolors = true
o.number = true
o.relativenumber = true
o.signcolumn = "yes"
o.cursorline = true
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.smartindent = true
o.ignorecase = true
o.smartcase = true
o.undofile = true
o.splitright = true
o.splitbelow = true
o.scrolloff = 5
-- Shares the Wayland clipboard through wl-copy and wl-paste.
o.clipboard = "unnamedplus"

o.showmode = false
o.laststatus = 3
o.fillchars = { eob = " ", vert = "│" }
o.statusline = "%#CuiMode# %{toupper(mode())} %#CuiFile# %f%m %#StatusLine#%=%{&filetype}   %l:%c   %p%% "

vim.cmd.colorscheme("cui")
-- cui-theme sends this signal after it changes the colors.
vim.api.nvim_create_autocmd("Signal", {
	pattern = "SIGUSR1",
	nested = true,
	callback = function()
		vim.cmd.colorscheme("cui")
		vim.cmd.redraw({ bang = true })
	end,
})

local map = vim.keymap.set
map("n", "<leader>w", "<cmd>write<cr>", { desc = "Save" })
map("n", "<leader>q", "<cmd>quit<cr>", { desc = "Quit" })
map("n", "<leader>e", "<cmd>Explore<cr>", { desc = "File explorer" })
map("n", "<Esc>", "<cmd>nohlsearch<cr>")
for _, key in ipairs({ "h", "j", "k", "l" }) do
	map("n", "<C-" .. key .. ">", "<C-w>" .. key)
end
