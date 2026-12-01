-- Provide Tailwind CSS language-server support and buffer color highlighting.
--
-- Plugin:
--   - NvChad/nvim-colorizer.lua
--
-- External dependencies:
--   - Node.js
--   - Tailwind CSS Language Server
--
-- Install the language server outside Neovim:
--   mise use -g npm:@tailwindcss/language-server
--   mise reshim
--
-- Alternatively:
--   npm install --global @tailwindcss/language-server
--
-- Verify the installation in PowerShell:
--   tailwindcss-language-server --version
--
-- LSP:
--   - nvim-lspconfig provides the Tailwind CSS server definition.
--   - vim.lsp.enable() activates the server.
--   - Blink.cmp handles completion independently.
--
-- Notes:
--   - External executables are managed outside Neovim.
--   - No automatic executable installation.
--   - No Mason dependency.
--   - No nvim-cmp integration.
--   - Tailwind LSP provides additional color information to Colorizer.

-- ============================================================
-- Plugin installation
-- ============================================================

vim.pack.add({
  {
    src = "https://github.com/NvChad/nvim-colorizer.lua",
    name = "nvim-colorizer.lua",
  },
})

-- ============================================================
-- Tailwind CSS Language Server
-- ============================================================

-- The executable must already be installed and available in PATH.
-- nvim-lspconfig supplies the server configuration.

vim.lsp.enable("tailwindcss")

-- ============================================================
-- Tailwind CSS buffer color highlighting
-- ============================================================

require("colorizer").setup({
  filetypes = {
    "html",
    "css",
    "scss",
    "sass",
    "less",
    "javascript",
    "javascriptreact",
    "typescript",
    "typescriptreact",
    "vue",
    "svelte",
    "astro",
    "php",
    "blade",
    "mdx",
    "markdown",
    "html-eex",
    "heex",
    "templ",
  },

  options = {
    parsers = {
      tailwind = {
        enable = true,

        -- Use Tailwind CSS LSP for additional color information.
        lsp = true,
      },
    },
  },
})
