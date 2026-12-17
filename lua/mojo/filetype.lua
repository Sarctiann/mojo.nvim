local env = require("mojo.env")

local M = {}

--- @return nil
function M.setup()
	vim.filetype.add({
		extension = {
			mojo = "mojo",
			mojoc = "mojo",
			["🔥"] = "mojo",
		},
	})

	local augroup = vim.api.nvim_create_augroup("MojoFiletype", { clear = true })
	vim.api.nvim_create_autocmd({ "BufReadPre", "BufNewFile" }, {
		group = augroup,
		pattern = { "*.mojo", "*.mojoc", "*.🔥" },
		callback = function(ev)
			local path = vim.api.nvim_buf_get_name(ev.buf)
			env.activate_for_dir(path)
		end,
	})
end

return M
