-- Stage: Better Escape.
-- Enable the jk escape sequence globally in Insert mode.
--
-- Plugin:
--   - better-escape.nvim
--
-- Features:
--   - Press jk to leave Insert mode.
--   - Works in every filetype.
--   - Preserves literal jk when the sequence is not completed
--     within the configured timeout.

vim.pack.add({
  {
    src = "https://github.com/max397574/better-escape.nvim",
    name = "better-escape.nvim",
  },
})

require("better_escape").setup({
  timeout = vim.o.timeoutlen,
  default_mappings = false,

  mappings = {
    i = {
      j = {
        k = "<Esc>",
      },
    },
  },
})
