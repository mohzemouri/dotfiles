vim.api.nvim_create_user_command("ToggleFormatter", function()
	require("utils.editor").toggle_formatter()
end, { desc = "Toggle formatter for current buffer" })

vim.api.nvim_create_user_command("Packupdate", function()
	vim.pack.update()
end, { desc = "Update neovim plugins" })
