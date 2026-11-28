-- C and C++ debugging configuration.
-- The shared DAP setup owns adapter registration.
--
-- Requirements:
--   - nvim-dap
--   - lldb-dap
--   - GCC or Clang
--
-- Features:
--   - Launch compiled C and C++ executables.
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
      "Executable: ",
      vim.fn.getcwd() .. "/",
      "file"
    )

    if path == "" then
      return dap.ABORT
    end

    return path
  end

  -- ============================================================
  -- Shared Launch Configuration
  -- ============================================================

  local launch_configuration = {
    type = "lldb",
    request = "launch",

    program = select_executable,

    cwd = function()
      return vim.fn.getcwd()
    end,

    stopOnEntry = true,
    args = {},
    runInTerminal = false,
  }

  -- ============================================================
  -- C Debugging
  -- ============================================================

  dap.configurations.c = {
    vim.tbl_extend("force", launch_configuration, {
      name = "Launch C Executable",
    }),
  }

  -- ============================================================
  -- C++ Debugging
  -- ============================================================

  dap.configurations.cpp = {
    vim.tbl_extend("force", launch_configuration, {
      name = "Launch C++ Executable",
    }),
  }
end

return M

