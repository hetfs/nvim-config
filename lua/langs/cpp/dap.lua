 
-- C++ debugging configuration.
-- The shared DAP setup owns adapter registration.
--
-- Requirements:
--   - nvim-dap
--   - lldb-dap
--   - GCC or Clang
--
-- Features:
--   - Launch compiled C++ executables.
--   - Select the executable interactively.
--   - Use the current working directory.
--   - Stop at program entry.
--   - Accept command-line arguments.

local M = {}

function M.setup()
  local dap = require("dap")

  -- ============================================================
  -- Executable Selection
  -- ============================================================

  local function select_executable()
    local path = vim.fn.input(
      "C++ executable: ",
      vim.fn.getcwd() .. "/",
      "file"
    )

    if path == "" then
      return dap.ABORT
    end

    return vim.fn.fnamemodify(path, ":p")
  end

  -- ============================================================
  -- C++ Debugging
  -- ============================================================

  dap.configurations.cpp = {
    {
      name = "Launch C++ Executable",
      type = "lldb",
      request = "launch",

      program = select_executable,

      cwd = function()
        return vim.fn.getcwd()
      end,

      stopOnEntry = true,
      args = {},
      runInTerminal = false,
    },
  }
end

return M
