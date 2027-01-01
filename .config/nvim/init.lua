
-- wallpaper colors, transparent
vim.opt.termguicolors = true
pcall(vim.cmd.colorscheme, "wallpaper")
vim.api.nvim_create_autocmd("Signal", { pattern = "SIGUSR1", callback = function()
  pcall(vim.cmd.colorscheme, "wallpaper"); vim.cmd("redraw!")
end })
