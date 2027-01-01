vim.cmd("highlight clear")
vim.g.colors_name = "wallpaper"
local function hi(group, opts) vim.api.nvim_set_hl(0, group, opts) end
local fg, dim = "#e1e2e6", "#8a9199"
local p, s, t = "#8fcdfd", "#b2c9de", "#f7bc66"
local err = "#ffb4ab"
local box = "#272a2d"

for _, g in ipairs({ "Normal", "NormalNC", "NormalFloat", "SignColumn", "EndOfBuffer", "MsgArea" }) do
  hi(g, { fg = fg, bg = "NONE" })
end
hi("LineNr", { fg = dim })
hi("CursorLineNr", { fg = p, bold = true })
hi("CursorLine", { bg = "NONE" })
hi("Visual", { bg = box })
hi("Pmenu", { fg = fg, bg = box })
hi("PmenuSel", { fg = "#00344f", bg = p })
hi("StatusLine", { fg = p, bg = "NONE", bold = true })
hi("StatusLineNC", { fg = dim, bg = "NONE" })
hi("WinSeparator", { fg = dim })
hi("FloatBorder", { fg = p })
hi("Search", { fg = "#ffffff", bg = "#296e99" })
hi("Comment", { fg = dim, italic = true })
for _, g in ipairs({ "Statement", "Keyword", "Conditional", "Repeat", "@keyword" }) do hi(g, { fg = p, bold = true }) end
for _, g in ipairs({ "String", "Character" }) do hi(g, { fg = t }) end
for _, g in ipairs({ "Function", "@function", "Type", "Title", "Directory" }) do hi(g, { fg = s }) end
for _, g in ipairs({ "Constant", "Number", "Boolean", "PreProc", "Special" }) do hi(g, { fg = t }) end
for _, g in ipairs({ "Identifier", "@variable", "Operator", "Delimiter" }) do hi(g, { fg = fg }) end
for _, g in ipairs({ "Error", "ErrorMsg", "DiagnosticError" }) do hi(g, { fg = err }) end
