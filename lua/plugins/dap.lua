-- Stage 31: Debug Adapter Protocol.
-- Provide debugging support through nvim-dap.
--
-- Plugins:
--   - nvim-dap
--   - nvim-dap-ui
--   - nvim-nio
--   - nvim-dap-virtual-text
--
-- Features:
--   - Breakpoints and conditional breakpoints.
--   - Start, pause, continue, and terminate sessions.
--   - Step into, over, and out.
--   - Inspect variables, scopes, stacks, and watches.
--   - Display variable values inline.
--
-- Language-specific adapters are configured separately.

vim.pack.add({
  {
    src = "https://github.com/mfussenegger/nvim-dap",
    name = "nvim-dap",
  },
  {
    src = "https://github.com/nvim-neotest/nvim-nio",
    name = "nvim-nio",
  },
  {
    src = "https://github.com/rcarriga/nvim-dap-ui",
    name = "nvim-dap-ui",
  },
  {
    src = "https://github.com/theHamsta/nvim-dap-virtual-text",
    name = "nvim-dap-virtual-text",
  },

  {
    src = "https://github.com/jbyuki/one-small-step-for-vimkind",
    name = "one-small-step-for-vimkind",
  },
})
