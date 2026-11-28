 
-- DAP configuration.
-- Configure debugger adapters, the debugging interface,
-- visual indicators, virtual text, and automatic UI management.

local M = {}

function M.setup()
  local dap = require("dap")
  local dapui = require("dapui")

  -- ============================================================
  -- Debugger Highlights
  -- ============================================================

  vim.api.nvim_set_hl(0, "DapStoppedLine", {
    default = true,
    link = "Visual",
  })

  -- ============================================================
  -- Debugger Signs
  -- ============================================================

  local signs = {
    Breakpoint = {
      text = "●",
      texthl = "DiagnosticError",
    },
    BreakpointCondition = {
      text = "◆",
      texthl = "DiagnosticWarn",
    },
    LogPoint = {
      text = "◆",
      texthl = "DiagnosticInfo",
    },
    Stopped = {
      text = "▶",
      texthl = "DiagnosticOk",
      linehl = "DapStoppedLine",
    },
    Rejected = {
      text = "✗",
      texthl = "DiagnosticError",
    },
  }

  for name, sign in pairs(signs) do
    vim.fn.sign_define("Dap" .. name, sign)
  end

  -- ============================================================
  -- DAP UI
  -- ============================================================

  dapui.setup({
    icons = {
      expanded = "▾",
      collapsed = "▸",
      current_frame = "▸",
    },

    controls = {
      enabled = true,
      element = "repl",

      icons = {
        pause = "⏸",
        play = "▶",
        step_into = "↓",
        step_over = "→",
        step_out = "↑",
        step_back = "←",
        run_last = "↻",
        terminate = "□",
        disconnect = "⏏",
      },
    },

    element_mappings = {},

    expand_lines = true,
    force_buffers = true,

    layouts = {
      {
        elements = {
          {
            id = "scopes",
            size = 0.30,
          },
          {
            id = "breakpoints",
            size = 0.20,
          },
          {
            id = "stacks",
            size = 0.30,
          },
          {
            id = "watches",
            size = 0.20,
          },
        },
        size = 40,
        position = "left",
      },
      {
        elements = {
          {
            id = "repl",
            size = 0.60,
          },
          {
            id = "console",
            size = 0.40,
          },
        },
        size = 10,
        position = "bottom",
      },
    },

    floating = {
      max_height = nil,
      max_width = nil,
      border = "rounded",

      mappings = {
        close = { "q", "<Esc>" },
      },
    },

    windows = {
      indent = 1,
    },

    render = {
      max_type_length = nil,
      max_value_lines = 100,
    },
  })

  -- ============================================================
  -- Virtual Text
  -- ============================================================

  require("nvim-dap-virtual-text").setup({
    enabled = true,
    enabled_commands = true,
    highlight_changed_variables = true,
    highlight_new_as_changed = true,
    show_stop_reason = true,
    commented = false,
    only_first_definition = true,
    all_references = false,
    clear_on_continue = false,

    display_callback = function(variable)
      if #variable.value > 30 then
        return variable.name
          .. " = "
          .. string.sub(variable.value, 1, 27)
          .. "..."
      end

      return variable.name .. " = " .. variable.value
    end,
  })

  -- ============================================================
  -- Automatic UI Management
  -- ============================================================

  -- Clear existing callbacks before registering them again.
  -- This prevents duplicate or stale callbacks if setup runs
  -- more than once during the Neovim session.

  dap.listeners.after.event_initialized["dapui_config"] = nil
  dap.listeners.before.event_terminated["dapui_config"] = nil
  dap.listeners.before.event_exited["dapui_config"] = nil

  dap.listeners.after.event_initialized["dapui_config"] = function()
    dapui.open()
  end

  dap.listeners.before.event_terminated["dapui_config"] = function()
    dapui.close()
  end

  dap.listeners.before.event_exited["dapui_config"] = function()
    dapui.close()
  end

  -- ============================================================
  -- Debugger Adapters
  -- ============================================================

  local adapters = require("config.dap.adapters")

  -- LLDB: Native C and C++ debugging.
  dap.adapters.lldb = adapters.lldb

  -- OSV: Neovim Lua runtime debugging.
  dap.adapters.nlua = adapters.nlua

  -- ============================================================
  -- Language-specific Configurations
  -- ============================================================

  -- Neovim Lua debugging.
  require("langs.lua.dap").setup()

  -- C debugging.
  require("langs.c.dap").setup()

  -- C++ debugging.
  require("langs.cpp.dap").setup()
end

return M
