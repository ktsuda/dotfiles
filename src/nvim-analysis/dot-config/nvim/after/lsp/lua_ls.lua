return {
  cmd = { "lua-language-server" },
  filetypes = { "lua" },
  root_markers = { ".luarc.json", ".luarc.jsonc" },
  settings = {
    Lua = {
      hint = { enable = true },
      runtime = { version = "LuaJIT" },
      diagnostics = { globals = { "vim", "require", "rex" } },
      workspace = { library = vim.api.nvim_get_runtime_file("", true) },
    },
    telemetry = { enable = false },
  },
}
