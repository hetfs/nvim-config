-- Lua debugging configurations.
-- Use the centrally registered OSV adapter.

local M = {}

function M.setup()
  local dap = require("dap")

  dap.configurations.lua = {
    {
      type = "nlua",
      request = "attach",
      name = "Run this file",
      start_neovim = {},
    },
    {
      type = "nlua",
      request = "attach",
      name = "Attach to running Neovim (8086)",
      host = "127.0.0.1",
      port = 8086,
    },
  }
end

return M
