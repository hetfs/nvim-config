-- DAP adapter registry.
-- Define language debugger adapters centrally.

local M = {}

-- ============================================================
-- Native Debugging
-- ============================================================

-- LLDB: C, C++, Rust and other native applications.
M.lldb = {
  type = "executable",
  command = "lldb-dap",
}

-- ============================================================
-- Lua Debugging
-- ============================================================

-- OSV: Debug Lua code running inside Neovim.
M.nlua = function(callback, config)
  local dap = require("dap")

  local adapter = {
    type = "server",
    host = config.host or "127.0.0.1",
    port = config.port or 8086,
  }

  -- Start a Neovim instance for debugging.
  if config.start_neovim then
    local original_dap_run = dap.run

    dap.run = function(debug_config)
      adapter.port = debug_config.port
      adapter.host = debug_config.host
    end

    require("osv").run_this()

    dap.run = original_dap_run
  end

  -- Return the adapter definition to nvim-dap.
  callback(adapter)
end

return M

