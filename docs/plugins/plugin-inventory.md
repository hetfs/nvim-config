# Plugin Inventory

## Purpose

This document defines the plugin architecture, selected dependencies, integration responsibilities, implementation and activation status, roadmap assignments, and behavioral acceptance requirements for `nvim-config`.

The project follows a **native-first, selective-plugin approach**. Neovim's built-in capabilities take priority. External plugins are introduced only when they provide a justified benefit that cannot be adequately achieved through native functionality or existing project integrations.

This inventory is the architectural reference for:

- Plugin admission, replacement, and retirement.
- Plugin ownership and module boundaries.
- Upstream repositories and shared dependencies.
- Repository implementation and startup activation.
- Roadmap assignments and acceptance requirements.
- Runtime, interactive, and regression validation.

The inventory must describe the actual repository and documented project decisions. It must not become an aspirational list of plugins copied from other Neovim distributions.

> **Approval is not installation. Installation is not activation. Activation is not behavioral acceptance.**

A plugin's presence in this inventory does not independently establish that it is installed, loaded, configured correctly, or fully validated.

## 1. Plugin Admission Policy

A plugin is not accepted merely because it is popular, widely used, or included in another Neovim distribution.

Every candidate must be evaluated against the following criteria.

| Criterion | Evaluation |
|---|---|
| Purpose | Does it address a concrete project requirement? |
| Native alternative | Can Neovim already provide the required functionality? |
| Architectural fit | Does it respect existing module boundaries and initialization responsibilities? |
| Overlap | Does it duplicate an existing plugin or workflow? |
| Dependencies | Does it introduce external executables, libraries, parsers, or runtime requirements? |
| Maintenance | Is it maintained and compatible with the minimum supported Neovim version? |
| Complexity | Is its configuration and maintenance cost justified? |
| Stage fit | Does it belong to an assigned roadmap stage? |
| Validation | Can its actual behavior be tested? |
| Replaceability | Can it be removed or replaced without destabilizing unrelated functionality? |

A candidate should be admitted only when its purpose, upstream repository, integration strategy, dependencies, and validation requirements are understood.

### 1.1 Native-first evaluation

Evaluate alternatives in the following order:

1. Neovim's built-in APIs and functionality.
2. Existing shared configuration modules.
3. Features already provided by accepted plugins.
4. New plugins when existing alternatives are insufficient.

Avoid introducing plugins that merely duplicate native functionality without providing a meaningful improvement.

### 1.2 Plugin management

The project uses Neovim's native `vim.pack` API for plugin management.

The following rules apply:

- Do not introduce `lazy.nvim` as an alternative plugin manager.
- Keep plugin specifications and configuration within `lua/plugins/`.
- Keep plugin setup explicit and predictable.
- Avoid duplicate installations of shared repositories.
- Keep plugin loading eager through Stage 15.
- Evaluate lazy loading in Stage 16 only when measurements and compatibility testing justify it.
- Verify plugin-management behavior against the minimum supported Neovim version.

**Minimum supported version: Neovim 0.12.0.**

### 1.3 External tools and dependencies

External executables are managed separately from Neovim plugins.

Examples include:

- Language servers.
- Formatters and linters.
- Debug adapters.
- Compilers and build tools.
- Git utilities.
- Shell utilities.
- Markdown and documentation tools.

Their installation, verification, and platform-specific requirements belong in the dependency documentation and corresponding installation workflows.

The project does not use Mason as its default external-tool installation mechanism.

Neovim startup must not silently install or update external executables.

### 1.4 Shared plugin repositories

Some upstream repositories provide multiple independent modules.

For example, `mini.nvim` supplies several Mini modules. The repository should be installed once, while individual modules are configured independently and enabled only when required.

The same principle applies to shared dependencies such as `plenary.nvim` and `nvim-nio`.

Do not create duplicate plugin specifications for the same upstream repository simply to support additional integrations.

### 1.5 Official repository references

Plugin links in this document point to upstream project repositories rather than unofficial mirrors, plugin collections, or third-party installation guides.

When a plugin has been renamed, transferred, archived, or replaced, update its repository reference after verifying the upstream project.

For locally named integrations whose upstream identity cannot be established from the repository specification, do not invent a GitHub URL.

## 2. Inventory Status Definitions

Plugin admission, repository implementation, startup activation, and behavioral acceptance are separate dimensions. Each must be evaluated independently.

### 2.1 Admission status

| Status | Meaning |
|---|---|
| Accepted | Approved for a defined purpose and architectural role. |
| Candidate | Under consideration; not approved for installation. |
| Deferred | Deliberately postponed pending a later stage or additional evidence. |
| Rejected | Evaluated and not selected for the current architecture. |
| Retired | Previously accepted but removed from the active architecture. |

### 2.2 Implementation and activation status

| Status | Meaning |
|---|---|
| Implemented | A corresponding configuration module or integration exists in the repository. |
| Loaded | The module is explicitly required by the current startup configuration. |
| Conditional | The module is loaded only when its configuration conditions are satisfied. |
| Disabled | The module exists but is not activated through the main startup configuration. |
| Planned | The integration is assigned to a roadmap stage but is not confirmed as implemented. |

### 2.3 Acceptance status

| Status | Meaning |
|---|---|
| Not tested | No relevant validation result has been established. |
| Partially validated | Some implementation or workflow checks have passed. |
| Behaviorally verified | The intended interactive functionality has been tested. |
| Accepted for stage | The applicable implementation and acceptance criteria have been satisfied. |
| Pending | Required validation or acceptance work remains outstanding. |

These statuses must not be used interchangeably.

For example, a plugin can be architecturally accepted, implemented, and loaded while its interactive behavior remains unverified.

### 2.4 Evidence requirements

| Evidence | What it establishes |
|---|---|
| Plugin specification | The repository declares the plugin. |
| Configuration module | Plugin configuration exists. |
| Startup reference | The module is requested during initialization. |
| Successful startup | Configuration loads through the tested startup path. |
| Health check | Applicable plugin health checks pass. |
| Keymap inspection | Expected mappings are registered. |
| Behavioral test | The intended feature works in actual use. |
| Regression test | Existing workflows remain intact. |
| Stage acceptance | All defined stage criteria are satisfied. |

A successful syntax check, module load, plugin installation, or mapping registration does not independently establish behavioral acceptance.

## 3. Repository Organization and Plugin Ownership

Plugin specifications and configuration modules are maintained in `lua/plugins/`.

The supplied repository organization is:

```text
lua/
└── plugins/
    ├── ansi-esc.lua
    ├── ansible.lua
    ├── better-escape.lua
    ├── blink-cmp.lua
    ├── blink-edit.lua
    ├── bufferline.lua
    ├── chezmoi.lua
    ├── codecompanion.lua
    ├── colorscheme.lua
    ├── conform.lua
    ├── csvview.lua
    ├── dap.lua
    ├── dial.lua
    ├── diffview.lua
    ├── flash.lua
    ├── friendly-snippets.lua
    ├── fzf-lua.lua
    ├── git-conflict.lua
    ├── gitsigns.lua
    ├── grug-far.lua
    ├── harpoon.lua
    ├── illuminate.lua
    ├── lazydev.lua
    ├── lsp.lua
    ├── lualine.lua
    ├── maximizer.lua
    ├── md-render.lua
    ├── mini-ai.lua
    ├── mini-icons.lua
    ├── mini-move.lua
    ├── mini-pairs.lua
    ├── mini-sessions.lua
    ├── mini-surround.lua
    ├── noice.lua
    ├── octo.lua
    ├── plenary.lua
    ├── powershell.lua
    ├── project.lua
    ├── shell.lua
    ├── snacks.lua
    ├── spider.lua
    ├── tailwind.lua
    ├── todo-comments.lua
    ├── treesitter.lua
    ├── trouble.lua
    ├── ts-autotag.lua
    ├── twilight.lua
    ├── which-key.lua
    ├── yanky.lua
    ├── zen-mode.lua
    └── neotest/
        ├── adapters.lua
        └── init.lua
```

The plugin directory is the repository's plugin integration layer. Shared behavior and language-specific workflows remain in their respective configuration modules.

The presence of a plugin module does not imply that it is loaded from `init.lua`.

## 4. Plugin Loading and Activation

The main startup file explicitly loads plugin modules in functional groups.

This section records the activation decisions supplied for the current `init.lua`. These references should be checked against the actual startup file whenever the inventory is updated.

### 4.1 Core and appearance

| Module | Responsibility | Startup state |
|---|---|---|
| `plugins.colorscheme` | Colorscheme configuration | Loaded |
| `plugins.mini-icons` | Icon integration | Loaded |
| `plugins.trouble` | Structured diagnostics and location views | Loaded |
| `plugins.dap` | Debugging plugin declarations | Loaded |

The colorscheme and icon integrations are initialized before the main navigation and editing integrations.

### 4.2 Navigation and discovery

| Module | Responsibility | Startup state |
|---|---|---|
| `plugins.snacks` | Picker and selected UI workflows | Loaded |
| `plugins.yanky` | Yank history and enhanced put operations | Loaded |
| `plugins.fzf-lua` | Fuzzy finding | Loaded |
| `plugins.flash` | Fast motion and search navigation | Loaded |
| `plugins.spider` | Word and subword motion | Loaded |
| `plugins.harpoon` | Marked-file navigation | Loaded |
| `plugins.grug-far` | Search and replace | Loaded |
| `plugins.todo-comments` | TODO annotation discovery | Loaded |

Snacks must be loaded before Yanky because the Yanky configuration registers its Snacks Picker integration during setup.

Snacks Picker and fzf-lua remain separate integrations. Their responsibilities and mappings must not silently overlap.

### 4.3 Editing and text manipulation

| Module | Responsibility | Startup state |
|---|---|---|
| `plugins.mini-ai` | Enhanced text objects | Loaded |
| `plugins.mini-surround` | Surround editing | Loaded |
| `plugins.mini-move` | Move selected text and lines | Loaded |
| `plugins.dial` | Increment and decrement operations | Loaded |
| `plugins.csvview` | CSV viewing and navigation | Loaded |

The Mini modules reuse the shared `mini.nvim` repository where applicable.

### 4.4 Syntax and language tooling

| Module | Responsibility | Startup state |
|---|---|---|
| `plugins.treesitter` | Tree-sitter parser integration | Loaded |
| `plugins.ts-autotag` | Automatic tag closing and renaming | Loaded |
| `plugins.lsp` | LSP plugin integration and server definitions | Loaded |
| `plugins.powershell` | PowerShell-specific plugin integration | Loaded |
| `plugins.shell` | Shell integration | Loaded |
| `plugins.lazydev` | Lua development integration | Loaded |
| `plugins.neotest` | Testing framework integration | Loaded |
| `plugins.tailwind` | Tailwind CSS integration | Loaded |

Language-specific behavior is activated through `lua/langs/`. Shared LSP behavior remains separate from individual server configurations.

### 4.5 Completion and snippets

| Module | Responsibility | Startup state |
|---|---|---|
| `plugins.blink-cmp` | Completion | Loaded |
| `plugins.friendly-snippets` | Snippet collection | Loaded |
| `plugins.mini-pairs` | Automatic paired-character behavior | Loaded |

Completion, snippet expansion, and paired-character behavior require separate behavioral verification.

### 4.6 Optional AI integrations

AI activation is controlled independently through `lua/config/ai.lua`.

| Module | Responsibility | Startup state |
|---|---|---|
| `plugins.blink-edit` | AI-assisted editing integration | Conditional |
| `plugins.codecompanion` | AI chat and assisted editing | Conditional |

Both integrations are loaded only when AI is enabled and their respective provider flags are enabled.

This separation keeps optional AI workflows independent of language-pack activation.

### 4.7 Shared configuration and Git workflows

| Module | Responsibility | Startup state |
|---|---|---|
| `plugins.illuminate` | Symbol-reference highlighting | Loaded |
| `plugins.conform` | Formatting integration | Loaded |
| `plugins.gitsigns` | Git change indicators and hunk operations | Loaded |
| `plugins.diffview` | Git diff and history presentation | Loaded |
| `plugins.git-conflict` | Merge-conflict navigation and resolution | Loaded |
| `plugins.octo` | GitHub issue and pull-request workflows | Loaded |
| `plugins.project` | Project-root and project-history workflows | Loaded |
| `plugins.mini-sessions` | Explicit session management | Loaded |

These integrations complement native LSP, Git, and session workflows rather than replacing them.

### 4.8 UI and focused editing

| Module | Responsibility | Startup state |
|---|---|---|
| `plugins.lualine` | Statusline | Loaded |
| `plugins.bufferline` | Buffer tabline | Disabled |
| `plugins.twilight` | Focused code presentation | Loaded |
| `plugins.zen-mode` | Focused editing layout | Loaded |
| `plugins.better-escape` | Escape-key workflow | Loaded |
| `plugins.noice` | Enhanced command-line and message UI | Disabled |
| `plugins.which-key` | Keymap discovery | Loaded |

Bufferline and Noice have configuration modules in the repository, but their corresponding startup references are commented out.

They must not be described as currently activated plugins until their startup configuration changes.

### 4.9 Other repository modules

| Module | Intended area |
|---|---|
| `plugins.ansi-esc` | ANSI escape-sequence handling |
| `plugins.ansible` | Ansible integration |
| `plugins.chezmoi` | Chezmoi integration |
| `plugins.maximizer` | Window maximization |
| `plugins.md-render` | Terminal-native Markdown rendering |
| `plugins.plenary` | Shared Lua utility dependency |
| `plugins.powershell` | PowerShell integration |
| `plugins.shell` | Shell integration |
| `plugins.tailwind` | Tailwind CSS integration |

Their detailed specifications, upstream identities, dependencies, and behavioral acceptance requirements must be verified in their respective modules before assigning stronger implementation or acceptance claims.

## 5. Functional Plugin Inventory

This section groups integrations by responsibility and identifies their upstream repositories.

The repository links identify upstream projects; they do not independently establish installation, activation, or behavioral acceptance.

### 5.1 Plugin management and shared dependencies

| Plugin or component | Upstream repository | Responsibility and policy |
|---|---|---|
| `vim.pack` | [Neovim](https://github.com/neovim/neovim) | Native plugin management; required |
| `plenary.nvim` | [nvim-lua/plenary.nvim](https://github.com/nvim-lua/plenary.nvim) | Shared Lua utility library; install once |
| `nvim-nio` | [nvim-neotest/nvim-nio](https://github.com/nvim-neotest/nvim-nio) | Asynchronous Lua dependency; required by DAP UI |
| `mini.nvim` | [echasnovski/mini.nvim](https://github.com/echasnovski/mini.nvim) | Shared repository for Mini modules; install once |
| `nvim-lspconfig` | [neovim/nvim-lspconfig](https://github.com/neovim/nvim-lspconfig) | Maintained LSP server definitions; accepted |

The project does not use `lazy.nvim` as its plugin manager.

The native interfaces `vim.lsp.config()` and `vim.lsp.enable()` remain the LSP configuration and activation mechanisms.

`nvim-lspconfig` supplies maintained server definitions. The project does not adopt its legacy `require("lspconfig")` configuration interface.

### 5.2 Colors, icons, and interface presentation

| Plugin | Upstream repository | Responsibility and policy |
|---|---|---|
| Catppuccin | [catppuccin/nvim](https://github.com/catppuccin/nvim) | Selected base colorscheme |
| mini.icons | [echasnovski/mini.nvim](https://github.com/echasnovski/mini.nvim) | Selected icon integration |
| lualine.nvim | [nvim-lualine/lualine.nvim](https://github.com/nvim-lualine/lualine.nvim) | Selected statusline |
| bufferline.nvim | [akinsho/bufferline.nvim](https://github.com/akinsho/bufferline.nvim) | Accepted; currently disabled |
| noice.nvim | [folke/noice.nvim](https://github.com/folke/noice.nvim) | Accepted; currently disabled |
| trouble.nvim | [folke/trouble.nvim](https://github.com/folke/trouble.nvim) | Selected diagnostics and location views |
| twilight.nvim | [folke/twilight.nvim](https://github.com/folke/twilight.nvim) | Selected focused code presentation |
| zen-mode.nvim | [folke/zen-mode.nvim](https://github.com/folke/zen-mode.nvim) | Selected focused editing layout |
| which-key.nvim | [folke/which-key.nvim](https://github.com/folke/which-key.nvim) | Selected mapping discovery |

