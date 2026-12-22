-- Colors of the current cui-theme. Falls back to the built-in scheme.
local path = (vim.env.XDG_CONFIG_HOME or vim.env.HOME .. "/.config") .. "/cui/theme/nvim.lua"
local ok, c = pcall(dofile, path)
if not ok then
	return
end

vim.cmd("highlight clear")
vim.o.background = c.variant
vim.g.colors_name = "cui"

-- Mix two "#rrggbb" colors; amount is the share of the first.
local function mix(a, b, amount)
	local out = "#"
	for i = 2, 6, 2 do
		local x, y = tonumber(a:sub(i, i + 1), 16), tonumber(b:sub(i, i + 1), 16)
		out = out .. string.format("%02x", math.floor(x * amount + y * (1 - amount) + 0.5))
	end
	return out
end

local groups = {
	Normal = { fg = c.text, bg = c.bg },
	NormalFloat = { fg = c.text, bg = c.panel },
	FloatBorder = { fg = c.line, bg = c.panel },
	FloatTitle = { fg = c.accent, bg = c.panel, bold = true },
	CursorLine = { bg = c.panel },
	CursorLineNr = { fg = c.accent, bold = true },
	LineNr = { fg = c.faint },
	SignColumn = { bg = c.bg },
	WinSeparator = { fg = c.line },
	Visual = { bg = c.raised },
	Search = { bg = mix(c.yellow, c.bg, 0.3) },
	CurSearch = { fg = c.bg, bg = c.yellow },
	IncSearch = { fg = c.bg, bg = c.orange },
	StatusLine = { fg = c.muted, bg = c.panel },
	StatusLineNC = { fg = c.faint, bg = c.panel },
	CuiMode = { fg = c.on_accent, bg = c.accent, bold = true },
	CuiFile = { fg = c.text, bg = c.raised },
	Pmenu = { fg = c.muted, bg = c.panel },
	PmenuSel = { fg = c.text, bg = c.raised, bold = true },
	PmenuThumb = { bg = c.line },
	MatchParen = { fg = c.orange, bold = true, underline = true },
	NonText = { fg = c.line },
	Whitespace = { fg = c.line },
	EndOfBuffer = { fg = c.bg },
	Directory = { fg = c.accent },
	Title = { fg = c.accent, bold = true },
	ErrorMsg = { fg = c.red },
	WarningMsg = { fg = c.yellow },
	Question = { fg = c.green },
	Comment = { fg = c.faint, italic = true },
	Constant = { fg = c.orange },
	String = { fg = c.green },
	Identifier = { fg = c.text },
	Function = { fg = c.blue },
	Statement = { fg = c.purple },
	Operator = { fg = c.muted },
	PreProc = { fg = c.pink },
	Type = { fg = c.cyan },
	Special = { fg = c.pink },
	Delimiter = { fg = c.muted },
	Todo = { fg = c.bg, bg = c.yellow, bold = true },
	Added = { fg = c.green },
	Changed = { fg = c.blue },
	Removed = { fg = c.red },
	DiffAdd = { bg = mix(c.green, c.bg, 0.18) },
	DiffChange = { bg = mix(c.blue, c.bg, 0.12) },
	DiffDelete = { bg = mix(c.red, c.bg, 0.18) },
	DiffText = { bg = mix(c.blue, c.bg, 0.3) },
	DiagnosticError = { fg = c.red },
	DiagnosticWarn = { fg = c.yellow },
	DiagnosticInfo = { fg = c.blue },
	DiagnosticHint = { fg = c.cyan },
}

for name, spec in pairs(groups) do
	vim.api.nvim_set_hl(0, name, spec)
end
