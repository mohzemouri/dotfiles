-- Helper function to remove background colors while preserving foreground/styles
local function set_transparent()
	local groups = {
		"Normal",
		"NormalNC",
		"NormalFloat",
		"FloatBorder",
		"SignColumn",
		"StatusLine",
		"StatusLineNC",
		"EndOfBuffer",
		"MsgArea",
	}

	for _, group in ipairs(groups) do
		-- Fetch existing highlight attributes so we don't wipe fg colors
		local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
		hl.bg = nil
		hl.ctermbg = nil
		vim.api.nvim_set_hl(0, group, hl)
	end
end

-- Custom highlights specifically for Matugen (Base16)
local function apply_matugen_highlights()
	local base16_ok, base16 = pcall(require, "base16-colorscheme")
	if not base16_ok or not base16.colors then
		return
	end

	local c = base16.colors
	local hi = function(group, opts)
		vim.api.nvim_set_hl(0, group, opts)
	end

	set_transparent()
	hi("Normal", { fg = c.base05, bg = "NONE" })
	hi("NormalNC", { fg = c.base05, bg = "NONE" })
	hi("Comment", { fg = c.base03, italic = true })
	hi("CursorLine", { bg = c.base01 })
end

-- Create an augroup to prevent duplicate autocmds if the config is reloaded
local theme_augroup = vim.api.nvim_create_augroup("CustomThemeHighlights", { clear = true })

vim.api.nvim_create_autocmd("ColorScheme", {
	group = theme_augroup,
	pattern = "catppuccin*",
	callback = set_transparent,
})

local ok, matugen = pcall(require, "matugen")

if ok then
	vim.api.nvim_create_autocmd("ColorScheme", {
		group = theme_augroup,
		pattern = "*",
		callback = function()
			if not (vim.g.colors_name and vim.g.colors_name:match("^catppuccin")) then
				apply_matugen_highlights()
			end
		end,
	})

	matugen.setup()
	apply_matugen_highlights()
else
	vim.cmd.colorscheme("catppuccin")
	set_transparent()
end
