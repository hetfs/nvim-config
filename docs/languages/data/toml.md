# TOML Support

## Overview

Stage 13 provides TOML language support through the existing data-language pack in `lua/langs/data.lua`.

The implementation integrates three components:

- **Taplo** provides Language Server Protocol (LSP) functionality, including TOML syntax diagnostics.
- **Conform** manages TOML formatting.
- **Tree-sitter** provides syntax parsing and highlighting.

Taplo serves as both the language server and formatter. These responsibilities remain separate within the editor configuration: native Neovim LSP manages language-server functionality, while Conform owns the formatting workflow.

TOML support remains part of the shared data-language pack alongside YAML, JSON, JSONC, JSON5, and jq. It does not introduce a separate TOML module or additional plugin.

### Design principles

- Use Taplo for TOML language-server support.
- Use Conform for formatting.
- Use Tree-sitter for syntax parsing and highlighting.
- Keep TOML configuration inside the existing data-language pack.
- Reuse the established native LSP configuration and activation workflow.
- Enable Taplo only when its executable is available.
- Reuse shared infrastructure rather than introducing duplicate modules or plugins.
- Keep external dependency installation separate from Neovim startup.

## 1. Dependencies

### 1.1 Requirements

| Dependency | Purpose |
|---|---|
| Neovim 0.12.0 or later | Native LSP configuration and activation |
| Taplo | TOML language server and formatter |
| Tree-sitter `toml` parser | TOML syntax parsing and highlighting |
| Conform | Shared formatting integration |
| nvim-treesitter | Parser installation and query management |

Taplo must be available through the system `PATH` for its language-server and formatter functionality.

Conform and Tree-sitter are existing project integrations, not additional TOML-specific dependencies.

### 1.2 Windows installation

Install Taplo using Windows Package Manager:

```powershell
winget install --id tamasfe.taplo --exact
```

Verify the installation:

```powershell
Get-Command taplo
taplo --version
```

The tested Windows installation used Taplo 0.10.0.

Official project: [Taplo](https://taplo.tamasfe.dev/)

Taplo installation remains an external dependency-management responsibility. Neovim must not install Taplo automatically during startup.

## 2. Architecture

The implementation is contained in:

```text
lua/
└── langs/
    └── data.lua
```

The data-language pack owns:

- TOML filetype-related configuration.
- TOML Tree-sitter parser metadata.
- Taplo language-server configuration and activation.
- Taplo formatter metadata through Conform.

There is no separate `lua/config/toml.lua` module.

### 2.1 Language server

The data-language pack uses the existing `taplo` server definition provided by `nvim-lspconfig`.

The server command is:

```lua
cmd = { "taplo", "lsp", "stdio" }
```

The server supports the `toml` filetype.

The configured root markers are:

```lua
root_markers = {
  ".taplo.toml",
  "taplo.toml",
  ".git",
}
```

The existing data-language pack configures and enables the server through the project's native LSP workflow:

- `vim.lsp.config()` defines the server configuration.
- `vim.lsp.enable()` activates the server.

The server is enabled only when the `taplo` executable is available.

The implementation does not use the legacy `require("lspconfig").taplo.setup()` interface.

### 2.2 Language-pack lifecycle

TOML support follows the existing Stage 13 data-language pack lifecycle.

The registry discovers and initializes the root-level data-language pack. TOML configuration is handled within that module rather than through a separate language-pack activation mechanism.

The implementation does not introduce a new language-server metadata contract or duplicate shared LSP infrastructure.

## 3. Language Features

### 3.1 Diagnostics

Taplo provides TOML syntax diagnostics through Neovim's native LSP client.

Invalid TOML should produce a diagnostic in the current buffer.

The following incomplete TOML section is invalid:

```toml
[project
```

The tested configuration produced a severity 1 diagnostic from the Taplo language server, reported as `Even Better TOML`.

This confirms syntax-diagnostic integration for the tested input. It does not establish validation of every TOML specification feature or project-specific schema.

### 3.2 Formatting

Conform uses Taplo as the TOML formatter.

The formatter registry includes:

| Filetype | Formatter |
|---|---|
| TOML (`toml`) | `taplo` |

Formatter discovery can be inspected with:

```vim
:ConformInfo
```

The tested formatter discovery returned:

```lua
{
  available = true,
  command = "taplo",
  name = "taplo",
}
```

Format the current buffer manually with:

```vim
:Format
```

Formatting on save remains disabled by default. LSP-formatting fallback also remains disabled.

Conform remains the default formatting owner even though Taplo also provides document-formatting capabilities through its language server.

### 3.3 Syntax parsing and highlighting

Tree-sitter uses the `toml` parser for TOML files.

The parser is managed through the existing Stage 08 Tree-sitter infrastructure and declared through the data-language pack's parser metadata.

The tested TOML buffer resolved to the TOML parser and displayed syntax highlighting successfully.

No separate TOML parser installation mechanism is required.

## 4. Configuration Boundaries

The TOML implementation follows the existing Stage 13 architecture.

| Responsibility | Component |
|---|---|
| Filetype detection | Neovim |
| Language-server functionality | Taplo |
| LSP client | Native Neovim LSP |
| LSP configuration and activation | Native `vim.lsp` API |
| Formatting | Conform |
| Syntax parsing and highlighting | Tree-sitter |
| Parser installation | Shared Tree-sitter infrastructure |
| External executable installation | Windows dependency scripts |

Taplo serves as both the language server and formatter. The editor configuration keeps these responsibilities separate: LSP handles language features, while Conform manages the normal formatting workflow.

No separate TOML plugin, configuration module, or formatting framework is required.

## 5. Validation

The TOML implementation was tested with Taplo 0.10.0 and Neovim 0.12.6.

### 5.1 Installation checks

The following commands were used:

```powershell
Get-Command taplo
taplo --version
```

The executable was available and its version was verified.

### 5.2 Language-server checks

| Test | Expected behavior | Result |
|---|---|---|
| Open a `.toml` file | Taplo attaches to the buffer | Passed |
| Inspect the LSP client | `taplo` is the active client | Passed |
| Invalid TOML syntax | Displays an LSP diagnostic | Passed |
| Project-root detection | Resolves using configured root markers | Passed |

The tested invalid TOML input was:

```toml
[project
```

Taplo reported the syntax error with severity 1.

### 5.3 Formatter checks

| Test | Expected behavior | Result |
|---|---|---|
| Formatter discovery | Taplo is available for TOML | Passed |
| `:Format` | Formats the current TOML buffer | Passed |

### 5.4 Tree-sitter checks

| Test | Expected behavior | Result |
|---|---|---|
| Open a TOML file | Resolves the `toml` parser | Passed |
| Syntax highlighting | TOML syntax is highlighted | Passed |

### 5.5 Repository validation

The following repository checks were reported as passing after the data-language pack changes:

```powershell
stylua --check .
nvim --headless -u NONE -l scripts/check-syntax.lua
nvim --headless -u init.lua -c "luafile scripts/smoke.lua"
git diff --check
```

Reported results:

- Repository-wide StyLua checks passed.
- All 33 Lua files passed syntax validation.
- The full smoke test passed all 17 reported checks.
- `git diff --check` reported no whitespace errors.

The smoke test validates the broader configuration. TOML-specific LSP, formatting, and Tree-sitter behavior were confirmed through the interactive tests described above.

These results document the reported validation environment; they should not be interpreted as cross-platform acceptance.

## 6. Deliberate Exclusions

The following features are outside the current implementation:

- A separate TOML configuration module.
- Additional TOML language-server plugins.
- Automatic Taplo installation during Neovim startup.
- Formatting on save by default.
- LSP-formatting fallback by default.
- Additional TOML-specific formatting plugins.
- A separate parser installation mechanism.

These exclusions keep TOML support consistent with the shared data-language pack and the project's native-first architecture.

## 7. Final Architecture Summary

| Area | Decision |
|---|---|
| Stage | 13 — Language Packs |
| Language pack | `lua/langs/data.lua` |
| Language server | Taplo |
| Tested Taplo version | 0.10.0 |
| LSP client | Native Neovim LSP |
| LSP definition provider | `nvim-lspconfig` |
| LSP configuration | `vim.lsp.config()` |
| LSP activation | `vim.lsp.enable()` |
| Server command | `taplo lsp stdio` |
| Filetype | `toml` |
| Root markers | `.taplo.toml`, `taplo.toml`, `.git` |
| Formatter | Taplo |
| Formatting integration | Conform |
| Manual formatting | `:Format` |
| Format-on-save | Disabled by default |
| LSP-formatting fallback | Disabled by default |
| Syntax parser | Tree-sitter `toml` |
| Parser installation | Shared Tree-sitter infrastructure |
| External dependency | Taplo |
| Separate TOML module | Not required |
| Additional TOML plugin | Not required |

## 8. References

- [Taplo documentation](https://taplo.tamasfe.dev/)
- [Taplo GitHub repository](https://github.com/tamasfe/taplo)
- [Taplo releases](https://github.com/tamasfe/taplo/releases)
- [Neovim LSP documentation](https://neovim.io/doc/user/lsp.html)
- [nvim-lspconfig](https://github.com/neovim/nvim-lspconfig)
- [Conform.nvim](https://github.com/stevearc/conform.nvim)
- [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter)

Upstream documentation should be checked against the dependency versions selected by the project. Moving upstream branches must not be treated as proof that a pinned version provides identical behavior.

---

**Document:** `docs/architecture/toml-support.md`

**Document status:** TOML language-server integration, formatting, and Tree-sitter functionality implemented and validated in the reported Windows environment.

**Stage:** 13 — Language Packs.

**Implementation:** TOML support is maintained inside `lua/langs/data.lua` and reuses the project's existing native LSP, Conform, and Tree-sitter infrastructure.
