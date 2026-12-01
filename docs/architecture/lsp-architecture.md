# Language Server Protocol (LSP)

## 1. Overview

Stage 09 establishes the native Language Server Protocol (LSP) integration in `nvim-config`.

The design follows the project's native-first principle:

**Neovim owns LSP configuration and activation; plugins provide supporting functionality.**

The architecture separates shared LSP behavior from language-specific server configuration. Language packs define the configuration for individual technologies, while a registry discovers and initializes the available packs.

The initial implementation provides Lua development support through:

- Neovim's native LSP client.
- Lua Language Server (LuaLS).
- `nvim-lspconfig` server definitions.
- `lazydev.nvim` for Neovim-aware Lua development.

The integration does not use Mason to install or manage language-server executables.

## 2. Design principles

The LSP architecture follows these principles:

- **Native LSP first:** Use Neovim's `vim.lsp.config()` and `vim.lsp.enable()` APIs for server configuration and activation.
- **Clear responsibilities:** Separate plugin setup, shared LSP behavior, language-specific configuration, and keymaps.
- **Explicit plugin management:** Manage Neovim plugins through the native `vim.pack` mechanism.
- **External tool management:** Install and manage language-server executables outside Neovim.
- **Local discovery:** Discover language packs from this configuration's own `lua/langs/` directory.
- **Incremental language support:** Introduce language-specific configuration through independent packs.
- **Direct module loading:** Load required configuration modules explicitly from the root `init.lua`.
- **Visible failures:** Invalid required modules and malformed language packs must produce explicit errors rather than being silently ignored.

## 3. Architecture

The LSP integration consists of five main components.

| Component | Responsibility |
|---|---|
| `lua/plugins/lsp.lua` | Installs `nvim-lspconfig`, which supplies language-server configuration definitions. |
| `lua/plugins/lazydev.lua` | Installs and configures `lazydev.nvim` for Neovim-aware Lua development. |
| `lua/config/lsp.lua` | Registers shared behavior for the native `LspAttach` event. |
| `lua/config/keymaps.lua` | Defines LSP buffer-local keymaps through `M.lsp(bufnr)`. |
| `lua/langs/` | Contains the language-pack registry and language-specific configuration. |

### 3.1 Responsibility boundaries

The architecture separates four responsibilities:

**Plugin management**

`vim.pack` manages the plugins declared by the configuration. Plugin modules configure their respective plugins.

**Server configuration and activation**

Neovim's native LSP APIs configure and enable language servers. The language packs own technology-specific settings.

**Shared attachment behavior**

The shared LSP module handles server attachment events and delegates common buffer-local keymap registration.

**External executables**

Language-server executables are installed and maintained independently of Neovim's plugin system.

`nvim-lspconfig` supplies server configuration definitions. It does not replace Neovim's native LSP client or install the language-server executable.

### 3.2 Startup flow

The root `init.lua` remains the explicit configuration entry point.

The LSP startup sequence is:

1. Load `plugins.lsp` so the server configuration definitions are available.
2. Load `plugins.lazydev` to configure Lua development support.
3. Load the shared keymaps and LSP attachment handler.
4. Initialize the language registry through `require("langs").setup()`.
5. The registry discovers and initializes the available language packs.
6. The Lua language pack configures and enables `lua_ls`.
7. When a language server attaches to a buffer, the `LspAttach` handler registers the shared LSP buffer-local keymaps.

```text
                     init.lua
                         |
          +--------------+--------------+
          |              |              |
      plugins.lsp   plugins.lazydev   config
          |              |              |
    nvim-lspconfig    lazydev.nvim   LSP + keymaps
          |                             |
          +--------------+--------------+
                         |
                  require("langs")
                         |
                  Language registry
                         |
                   lua.lua pack
                         |
                vim.lsp.config()
                         |
                vim.lsp.enable()
                         |
                    lua_ls
                         |
                     LspAttach
                         |
                 Buffer-local maps
```

The actual module-loading order is defined by the root `init.lua`. This diagram describes the logical dependencies rather than replacing the implementation.

## 4. Language-pack architecture

The language-pack system separates language-specific server configuration from shared LSP behavior.

### 4.1 Registry: `lua/langs/init.lua`

The registry is responsible for discovering and initializing language packs.

Its current responsibilities are:

- Resolve the configuration's own `lua/langs/` directory.
- Discover Lua files directly inside that directory.
- Exclude `init.lua` from language-pack discovery.
- Sort discovered pack names for deterministic initialization order.
- Require each discovered pack.
- Verify that each pack provides a `setup()` function.
- Call each discovered pack's `setup()` function.

Every discovered pack must therefore expose a valid `setup()` function.

A malformed pack must produce an explicit error instead of being silently accepted.

The current registry initializes every discovered pack. It does not provide user-controlled pack activation.

### 4.2 Lua language pack: `lua/langs/lua.lua`

The Lua language pack configures and enables the `lua_ls` server through Neovim's native LSP APIs.

Its current configuration includes:

- LuaJIT as the runtime.
- The Neovim `vim` global for diagnostics.
- Disabled third-party workspace checks.
- Disabled LuaLS telemetry.

The pack enables the server using:

```lua
vim.lsp.enable("lua_ls")
```

Server defaults, including the executable command, supported filetypes, and root markers, are supplied by the available `nvim-lspconfig` configuration unless explicitly overridden.

The language pack owns Lua-specific settings. Shared LSP behavior remains in the central configuration modules.

### 4.3 Adding another language

To introduce another language-server integration:

1. Create a new root-level language pack under `lua/langs/`.
2. Implement its `setup()` function.
3. Configure the server using Neovim's native LSP APIs.
4. Keep language-specific settings inside the relevant pack or an explicitly shared server module.
5. Reuse shared LSP behavior and keymap infrastructure.
6. Add appropriate automated and interactive validation.

The registry discovers root-level packs automatically, so a new pack does not require a separate registry entry.

The language-server executable must still be installed and available through the expected executable path.

Adding a language pack does not automatically provide its external executable, formatter, Treesitter parser, debugger, or other development tools.

## 5. Shared LSP behavior and keymaps

### 5.1 Attachment handler

`lua/config/lsp.lua` registers an autocmd for the native `LspAttach` event in the `nvim_config_lsp` augroup.

When a language server attaches to a buffer, the callback delegates LSP keymap registration to:

```lua
require("config.keymaps").lsp(event.buf)
```

This keeps shared attachment behavior independent of individual language packs.

The attachment handler should remain language-agnostic unless a concrete integration requirement justifies language-specific behavior.

### 5.2 LSP keymaps

The `M.lsp(bufnr)` function in `lua/config/keymaps.lua` registers the following buffer-local mappings:

| Mapping | Action | Scope |
|---|---|---|
| `gd` | Go to definition | Buffer-local |
| `gD` | Go to declaration | Buffer-local |

The mappings use descriptive labels to improve discoverability.

Registering a mapping does not guarantee that every language server supports the corresponding operation.

For example, the current LuaLS client advertises definition support but does not advertise declaration support. Consequently, `gd` is expected to work when the relevant definition capability is available, while `gD` may not provide a useful operation with that server.

Actual behavior depends on the capabilities of the attached server.

## 6. Lua development support

`lazydev.nvim` improves LuaLS awareness of Neovim APIs and relevant Lua libraries.

It is configured independently in:

```text
lua/plugins/lazydev.lua
```

`lazydev.nvim` does not install or replace the Lua language server.

The `lua-language-server` executable is an external dependency.

It should be installed and maintained through an appropriate external tool-management workflow, such as:

- The operating system's package manager.
- `mise`.
- Another explicitly managed external-tool installation method.

It must not be installed through Mason or treated as a Neovim plugin dependency.

This preserves the boundary between editor configuration and system-level tooling.

## 7. Dependencies and ownership

| Dependency or API | Responsibility |
|---|---|
| Neovim native LSP | Configures and enables language servers; handles attachment and LSP operations. |
| `vim.pack` | Manages plugin installations declared by the configuration. |
| `nvim-lspconfig` | Supplies language-server configuration definitions and defaults. |
| `lazydev.nvim` | Improves Lua development support and Neovim API awareness. |
| `lua-language-server` | External executable providing Lua language intelligence. |

The minimum supported Neovim version for this project is **0.12.0**.

### 7.1 Dependency ownership rules

The following rules apply:

- Neovim owns LSP configuration and activation.
- `nvim-lspconfig` supplies reusable server definitions.
- Language packs own technology-specific server settings.
- Shared configuration owns common attachment behavior.
- `vim.pack` owns Neovim plugin management.
- The external dependency system owns language-server executable installation.
- Neovim startup must not install or update external executables.

A missing required executable should be reported clearly. It should not trigger an implicit installation attempt.

## 8. Validation

Stage 09 validation covers configuration syntax, formatting, smoke tests, and interactive LSP behavior.

Run the following commands from the repository root:

```powershell
stylua --check .
nvim --headless -u NONE -l scripts/check-syntax.lua
nvim --headless -u init.lua -c "luafile scripts/smoke.lua"
git diff --check
```

### 8.1 Automated validation

The smoke test checks the relevant LSP integration, including:

- LSP plugin module loading.
- Language-pack registry loading.
- Lua language-pack configuration.
- Expected LuaLS settings.
- Server activation configuration.
- Shared LSP attachment handler.
- LSP keymap registration function.
- Existing configuration stages for regressions.

Automated checks validate configuration structure and expected behavior within the limits of the test environment.

They do not independently prove that an external language-server executable starts successfully or that a live client attaches to a buffer.

### 8.2 Interactive verification

Interactive verification should include:

- Confirming that LuaLS attaches to a Lua buffer.
- Verifying diagnostics.
- Testing hover behavior.
- Testing definition navigation.
- Checking the declaration mapping while accounting for the attached server's capabilities.

The results should be evaluated against the actual server capabilities and the availability of the required external executable.

### 8.3 Completion criteria

Do not treat successful module loading as proof of complete LSP functionality.

Keep the following states distinct:

- Configuration implemented.
- Automated checks passed.
- External executable available.
- Server successfully started and attached.
- Interactive behavior verified.
- Stage formally completed.

## 9. Current scope and future extension

Stage 09 establishes the shared native LSP foundation and initial Lua support.

It does not configure every language server or install all language-development tooling.

Additional language packs and external tools may be introduced as the project evolves.

Future integrations should reuse the existing architecture:

- Language-specific configuration belongs in the relevant pack.
- Shared attachment behavior belongs in central configuration.
- LSP activation uses Neovim's native APIs.
- Plugin management remains under `vim.pack`.
- External executable installation remains separate from Neovim startup.

The shared attachment handler and keymap interface should remain language-agnostic unless a concrete requirement justifies a change.

## 10. Architectural direction

The LSP integration follows three ownership layers.

**Layer 1: Language packs**

Own language-specific server configuration and activation.

**Layer 2: Shared LSP configuration**

Owns common attachment behavior and shared LSP keymaps.

**Layer 3: Neovim and supporting plugins**

Neovim owns the native LSP client and its lifecycle. Supporting plugins provide server definitions and additional development functionality.

```text
                   Language packs
                         |
             +-----------+-----------+
             |           |           |
            Lua        Python      Rust
             |           |           |
             +-----------+-----------+
                         |
                 Native LSP APIs
              vim.lsp.config/enable
                         |
                 Neovim LSP client
                         |
                     LspAttach
                         |
               Shared LSP behavior
                         |
                Buffer-local keymaps

        Supporting plugins: nvim-lspconfig,
                 lazydev.nvim

        External executables: installed and
             managed independently
```

The guiding principle is to keep shared LSP behavior centralized, language-specific configuration localized, plugin responsibilities explicit, and external tooling independent of Neovim plugin management.
