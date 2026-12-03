vim.api.nvim_create_user_command("TableAlign", function(opts)
  local lines = vim.api.nvim_buf_get_lines(0, opts.line1 - 1, opts.line2, false)
  local has_tab = false
  local has_comma = false

  for _, line in ipairs(lines) do
    if line:find("\t") then
      has_tab = true
    end
    if line:find(",") then
      has_comma = true
    end
  end

  local opt_s = ""
  if opts.args ~= "" then
    opt_s = string.format("-s '%s'", opts.args)
  elseif has_tab then
    opt_s = "-s $'\\t'"
  elseif has_comma then
    opt_s = "-s ','"
  end

  local cmd = string.format("%d,%d!column -t %s", opts.line1, opts.line2, opt_s)
  vim.cmd(cmd)
end, { range = "%", nargs = "?" })

vim.keymap.set({ "n", "v" }, "<leader>ta", ":TableAlign<CR>")
