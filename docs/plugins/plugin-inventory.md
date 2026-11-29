# Plugin Inventory

## Purpose

This document defines the plugin architecture, selected dependencies, integration responsibilities, implementation and activation status, roadmap assignments, and behavioral acceptance requirements for `nvim-config`.

The project follows a **native-first, selective-plugin approach**. Neovim's built-in capabilities take priority. External plugins are introduced only when they provide a justified benefit that cannot be adequately achieved through native functionality or existing project integrations.

This inventory is the architectural reference for:

- Plugin admission, replacement, and retirement.
- Plugin ownership and module boundaries.
- Official upstream repositories and shared dependencies.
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

The current repository organization is:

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

This section records the activation decisions visible in the current `init.lua`.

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
| maximizer | Upstream identity to verify | Repository module present; inspect implementation and stage assignment |

The project retains distinct ownership for statusline, tabline, diagnostics, command-line presentation, mapping discovery, and focused editing.

Do not introduce overlapping UI plugins without a documented requirement.

### 5.3 Navigation and search

| Plugin | Upstream repository | Responsibility and policy |
|---|---|---|
| snacks.nvim | [folke/snacks.nvim](https://github.com/folke/snacks.nvim) | Selected picker and navigation workflows |
| fzf-lua | [ibhagwan/fzf-lua](https://github.com/ibhagwan/fzf-lua) | Selected fuzzy finding |
| flash.nvim | [folke/flash.nvim](https://github.com/folke/flash.nvim) | Selected fast motion and search navigation |
| harpoon | [ThePrimeagen/harpoon](https://github.com/ThePrimeagen/harpoon) | Accepted marked-file navigation |
| grug-far.nvim | [MagicDuck/grug-far.nvim](https://github.com/MagicDuck/grug-far.nvim) | Selected search and replace |
| project.nvim | [ahmedkhalf/project.nvim](https://github.com/ahmedkhalf/project.nvim) | Accepted project-root and history workflows |
| nvim-spider | [chrisgrieser/nvim-spider](https://github.com/chrisgrieser/nvim-spider) | Accepted enhanced word and subword motion |
| todo-comments.nvim | [folke/todo-comments.nvim](https://github.com/folke/todo-comments.nvim) | Selected TODO discovery |

Snacks and fzf-lua remain independent navigation integrations.

Harpoon complements project.nvim rather than replacing its project-root and working-directory responsibilities.

### 5.4 Editing and text manipulation

| Plugin | Upstream repository | Responsibility and policy |
|---|---|---|
| mini.ai | [echasnovski/mini.nvim](https://github.com/echasnovski/mini.nvim) | Selected enhanced text objects |
| mini.move | [echasnovski/mini.nvim](https://github.com/echasnovski/mini.nvim) | Selected text movement |
| mini.surround | [echasnovski/mini.nvim](https://github.com/echasnovski/mini.nvim) | Selected surround editing |
| mini.pairs | [echasnovski/mini.nvim](https://github.com/echasnovski/mini.nvim) | Selected paired-character behavior |
| dial.nvim | [monaqa/dial.nvim](https://github.com/monaqa/dial.nvim) | Selected increment and decrement operations |
| yanky.nvim | [gbprod/yanky.nvim](https://github.com/gbprod/yanky.nvim) | Accepted yank history and enhanced put operations |
| better-escape.nvim | [max397574/better-escape.nvim](https://github.com/max397574/better-escape.nvim) | Selected escape-key workflow |
| vim-illuminate | [RRethy/vim-illuminate](https://github.com/RRethy/vim-illuminate) | Accepted symbol-reference highlighting |
| ansi-esc | Upstream identity to verify | Repository module present; verify implementation status |

Mini modules share the `mini.nvim` repository. Their configuration and acceptance remain independent.

### 5.5 Syntax, formatting, completion, and language integration

| Plugin | Upstream repository | Responsibility and policy |
|---|---|---|
| nvim-treesitter | [nvim-treesitter/nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter) | Selected parsing and highlighting |
| nvim-ts-autotag | [windwp/nvim-ts-autotag](https://github.com/windwp/nvim-ts-autotag) | Accepted automatic tag closing and renaming |
| conform.nvim | [stevearc/conform.nvim](https://github.com/stevearc/conform.nvim) | Selected formatting integration |
| blink.cmp | [Saghen/blink.cmp](https://github.com/Saghen/blink.cmp) | Selected completion |
| friendly-snippets | [rafamadriz/friendly-snippets](https://github.com/rafamadriz/friendly-snippets) | Selected snippet collection |
| lazydev.nvim | [folke/lazydev.nvim](https://github.com/folke/lazydev.nvim) | Selected Lua development integration |
| csvview.nvim | [hat0uma/csvview.nvim](https://github.com/hat0uma/csvview.nvim) | Selected CSV viewing and navigation |
| ansible | Upstream identity to verify | Repository module present; verify stage and validation |
| tailwind integration | Upstream identity to verify | Repository module present; verify specification and dependencies |
| PowerShell integration | Upstream identity to verify | Repository module present |
| Shell integration | Upstream identity to verify | Repository module present |
| Chezmoi integration | Upstream identity to verify | Repository module present |

External language servers, formatters, linters, compilers, parsers, and other executables are not Neovim plugins and must be documented separately.

### 5.6 Debugging and testing

| Plugin or component | Upstream repository | Responsibility and policy |
|---|---|---|
| nvim-dap | [mfussenegger/nvim-dap](https://github.com/mfussenegger/nvim-dap) | Selected Debug Adapter Protocol client |
| nvim-dap-ui | [rcarriga/nvim-dap-ui](https://github.com/rcarriga/nvim-dap-ui) | Selected debugging interface |
| nvim-dap-virtual-text | [theHamsta/nvim-dap-virtual-text](https://github.com/theHamsta/nvim-dap-virtual-text) | Selected variable-value presentation |
| nvim-nio | [nvim-neotest/nvim-nio](https://github.com/nvim-neotest/nvim-nio) | Required asynchronous dependency |
| neotest | [nvim-neotest/neotest](https://github.com/nvim-neotest/neotest) | Testing framework; module present and loaded |
| nvim-dap-osv | [jbyuki/one-small-step-for-vimkind](https://github.com/jbyuki/one-small-step-for-vimkind) | Lua debugging integration |

The DAP architecture separates shared debugger infrastructure from language-specific launch and attach configurations.

Neotest must be evaluated independently from the project's existing smoke tests and feature-specific Lua tests.

### 5.7 Git and GitHub

| Plugin | Upstream repository | Responsibility and policy |
|---|---|---|
| gitsigns.nvim | [lewis6991/gitsigns.nvim](https://github.com/lewis6991/gitsigns.nvim) | Selected Git change indicators and hunk operations |
| diffview.nvim | [sindrets/diffview.nvim](https://github.com/sindrets/diffview.nvim) | Selected Git diff and history presentation |
| git-conflict.nvim | [akinsho/git-conflict.nvim](https://github.com/akinsho/git-conflict.nvim) | Accepted merge-conflict navigation and resolution |
| octo.nvim | [pwntester/octo.nvim](https://github.com/pwntester/octo.nvim) | Accepted GitHub issue and pull-request workflows |
| project.nvim | [ahmedkhalf/project.nvim](https://github.com/ahmedkhalf/project.nvim) | Accepted project-root and history workflows |

Git remains the underlying version-control system.

GitHub CLI and Lazygit are external executables, not Neovim plugins. Their installation and authentication requirements must remain separate from plugin management.

### 5.8 AI integrations

| Plugin | Upstream repository | Responsibility and policy |
|---|---|---|
| blink-edit.nvim | Upstream identity to verify | Optional AI-assisted editing |
| codecompanion.nvim | [olimorris/codecompanion.nvim](https://github.com/olimorris/codecompanion.nvim) | Optional AI chat and assisted editing |

AI integrations are controlled through `lua/config/ai.lua`.

They must not become mandatory dependencies for the core editing environment.

External AI providers, local model servers, credentials, and network requirements must be documented independently.

## 6. Shared Repository and Dependency Rules

### 6.1 mini.nvim

The project uses multiple Mini modules from the shared [mini.nvim repository](https://github.com/echasnovski/mini.nvim).

The current integration includes:

- `mini.ai`
- `mini.icons`
- `mini.move`
- `mini.pairs`
- `mini.sessions`
- `mini.surround`

Each module has a separate responsibility and configuration entry point.

Do not install the same repository multiple times to obtain additional modules.

Admission and acceptance of individual Mini modules remain independent decisions.

### 6.2 plenary.nvim

[plenary.nvim](https://github.com/nvim-lua/plenary.nvim) is a shared Lua utility dependency used by selected integrations.

Install it once and reuse the shared declaration. Do not create duplicate repository entries for each consuming plugin.

### 6.3 nvim-nio

[nvim-nio](https://github.com/nvim-neotest/nvim-nio) provides asynchronous functionality required by the DAP UI integration.

Its dependency relationship must remain explicit in the DAP plugin configuration.

### 6.4 External dependencies

External executables must not be confused with plugin repositories.

| Tool category | Examples |
|---|---|
| Language servers | LuaLS, clangd, Marksman, vtsls |
| Formatters | Prettier, StyLua, Ruff |
| Linters | ShellCheck, markdownlint-cli2, Ruff |
| Debuggers | LLDB DAP, OSV |
| Build tools | CMake, compilers, Cargo |
| Git utilities | Git, GitHub CLI, Lazygit |
| Documentation tools | Mermaid and Markdown utilities |

The relevant language documentation and dependency documentation must describe installation, verification, and platform-specific requirements.

## 7. UI and Workflow Ownership

Plugin integrations must have distinct responsibilities. The following ownership boundaries apply to the current architecture.

| Workflow | Owner | Boundary |
|---|---|---|
| Plugin management | `vim.pack` | Native plugin management |
| Colorscheme | Catppuccin | Base editor appearance |
| Statusline | Lualine | Statusline presentation |
| Buffer tabline | Bufferline | Currently disabled |
| Picker workflows | Snacks | Selected picker and explorer functionality |
| Fuzzy finding | fzf-lua | Independent fuzzy-finding integration |
| Diagnostics and locations | Trouble | Structured diagnostic and location views |
| Command-line and messages | Noice | Currently disabled |
| Keymap discovery | Which-key | Mapping discovery |
| Git indicators | Gitsigns | Git changes and hunk operations |
| Git diff and history | Diffview | Diff and history presentation |
| Conflict resolution | Git Conflict | Merge-conflict workflows |
| Project navigation | project.nvim | Project detection and history |
| Marked-file navigation | Harpoon | Explicit file navigation |
| Yank history | Yanky | Yank and put history |
| Symbol references | vim-illuminate | Symbol-reference highlighting |
| Focused editing | Zen Mode and Twilight | Separate layout and code-presentation responsibilities |
| Markdown rendering | md-render | Default terminal-native rendering |
| Debugging | nvim-dap | Debugger client and workflows |

These boundaries must be preserved when adding or replacing plugins.

### 7.1 Native UI ownership

Native Neovim functionality remains preferred wherever it adequately satisfies the requirement.

Do not introduce additional notification, completion, input, or selection plugins merely to duplicate native UI functionality.

Any change to UI ownership must be documented and tested against existing integrations.

### 7.2 Snacks and fzf-lua

Both integrations are accepted.

Their responsibilities and keymaps must remain explicit.

Snacks must retain its shared setup path. Feature-specific configuration may be separated without duplicating core initialization.

### 7.3 Git and project ownership

Gitsigns, Diffview, Git Conflict, project.nvim, and Harpoon provide related but distinct workflows.

Do not turn these integrations into competing project-root, working-directory, or Git management systems.

### 7.4 Markdown ownership

`md-render.nvim` is the selected terminal-native Markdown rendering workflow.

Alternative renderers or browser-preview plugins require separate admission decisions.

Do not configure multiple renderers as competing defaults or reuse their keymaps without an explicit ownership decision.

## 8. Roadmap-Based Plugin Inventory

Plugin selection and implementation must remain aligned with `docs/architecture/roadmap.md`.

The stage information below preserves the documented project decisions and supplied roadmap status. It must be reconciled with the actual roadmap whenever assignments or acceptance criteria change.

### Stage 04 — Native Workflows

**Direction:** Native-first.

Native commenting and editing workflows should be evaluated before introducing additional plugins.

Commenting plugins are not admitted by default.

The native commenting workflow must be defined and behaviorally verified before the stage is closed.

### Stage 05 — Plugin Management and Colorscheme

| Component | Responsibility | Decision |
|---|---|---|
| `vim.pack` | Native plugin management | Required |
| Catppuccin | Colorscheme | Selected |

Do not introduce another plugin manager.

### Stage 06 — Mapping Discovery and Icons

| Plugin | Responsibility | Decision |
|---|---|---|
| which-key.nvim | Mapping discovery | Selected |
| mini.icons | Icon support | Selected |
| mini.nvim | Shared Mini repository | Install once |

### Stage 07 — Navigation and Editing

| Plugin | Responsibility | Decision |
|---|---|---|
| snacks.nvim | Picker and selected UI workflows | Selected |
| fzf-lua | Fuzzy finding | Selected |
| flash.nvim | Fast motion | Selected |
| mini.ai | Text objects | Selected |
| mini.move | Text movement | Selected |
| mini.surround | Surround editing | Selected |
| grug-far.nvim | Search and replace | Selected |
| todo-comments.nvim | TODO discovery | Selected |

Snacks and fzf-lua remain independent integrations.

### Stage 08 — Tree-sitter

| Component | Responsibility | Decision |
|---|---|---|
| nvim-treesitter | Syntax parsing and highlighting | Selected |
| Tree-sitter parsers | Language-specific parsing | Explicitly managed |
| Compiler toolchain | Parser compilation where required | External dependency |

Installing the plugin does not prove that every parser is installed, compiled, or working.

### Stage 09 — LSP and Lua Development

**Status:** Complete according to the supplied roadmap record.

| Component | Responsibility | Decision |
|---|---|---|
| Neovim native LSP | Configuration and activation | Required |
| nvim-lspconfig | Maintained server definitions | Accepted |
| lazydev.nvim | Lua development integration | Selected |
| LuaLS | Lua language server | External dependency |
| Mason | External-tool installation | Not selected |

The project uses `vim.lsp.config()` and `vim.lsp.enable()`.

Python-specific LSP integration belongs to its language stage and must not reopen the completed LSP foundation.

### Stage 10 — Completion and Snippets

**Status:** Implementation in place; interactive verification remains outstanding according to the supplied roadmap record.

| Plugin | Responsibility | Decision |
|---|---|---|
| blink.cmp | Completion | Selected |
| friendly-snippets | Snippets | Selected |
| mini.pairs | Paired-character behavior | Selected |

Completion, snippet expansion, and paired-character behavior must be tested independently.

### Stage 11 — Formatting and Linting

**Status:** Complete according to the supplied roadmap record.

| Component | Responsibility | Decision |
|---|---|---|
| conform.nvim | Formatting integration | Selected |
| Ruff | Python linting | External tool and language integration |
| Language-specific linters | Diagnostics | Managed through relevant language packs |

Formatting remains manual by default.

The project does not enable format-on-save by default or use LSP formatting fallback without a separate architectural decision.

### Stage 12 — Git, Root, and Sessions

**Status:** In progress according to the supplied roadmap record.

| Plugin | Responsibility | Decision |
|---|---|---|
| gitsigns.nvim | Git changes and hunk operations | Selected |
| project.nvim | Project-root and history workflows | Accepted |
| mini.sessions | Explicit session management | Selected |
| diffview.nvim | Git diff and history | Selected |
| git-conflict.nvim | Merge-conflict workflows | Accepted |
| Lazygit | Terminal Git interface | Optional external executable |

The implementation and validation status of individual workflows must be tracked separately.

Before closing the stage, verify the applicable Git, project navigation, session, and conflict-resolution workflows, along with documentation and dependency consistency.

### Stage 13 — Language Packs

**Status:** Complete according to the supplied roadmap record.

The language architecture contains 13 core language groups and five additional integrations.

**Core groups:**

1. C
2. CSS
3. HTML
4. JavaScript/TypeScript
5. JSON
6. Lua
7. Markdown
8. PowerShell
9. Python
10. Rust
11. Shell
12. TOML
13. YAML

**Additional integrations:**

- C++
- Docker
- Go
- MDX
- SQL

The language packs reuse the shared LSP, completion, formatting, and plugin architecture.

External language tools remain separately managed and documented.

### Stage 14 — Debugging and DAP

**Status:** In progress according to the supplied roadmap record.

| Plugin or dependency | Responsibility | Decision |
|---|---|---|
| nvim-dap | Debug Adapter Protocol client | Selected |
| nvim-dap-ui | Debugging interface | Selected |
| nvim-dap-virtual-text | Variable display | Selected |
| nvim-nio | Asynchronous dependency | Required |
| LLDB DAP | C and C++ debugging | External debugger |
| nvim-dap-osv | Lua debugging | Selected integration |

Shared DAP infrastructure belongs in `lua/config/dap/`.

Language-specific configurations belong in the corresponding language modules.

Current repository organization:

```text
lua/
├── config/
│   └── dap/
│       ├── adapters.lua
│       ├── lua.lua
│       └── setup.lua
├── langs/
│   ├── c/
│   │   └── dap.lua
│   ├── cpp/
│   │   └── dap.lua
│   └── lua/
│       └── dap.lua
└── plugins/
    └── dap.lua
```

The C and C++ workflows launch existing executables. They do not automatically compile source files.

Lua, C, and C++ validation has been reported as passing. Broader language coverage and formal stage acceptance remain outstanding according to the supplied roadmap record.

### Stage 15 — CodeCompanion

**Status:** Configuration implemented; formal acceptance pending according to the supplied roadmap record.

| Plugin or dependency | Responsibility | Decision |
|---|---|---|
| codecompanion.nvim | AI chat and assisted editing | Accepted |
| Local OpenAI-compatible server | Model endpoint | External service |

AI functionality remains optional and independent of language-pack activation.

Provider communication, configuration, and interactive workflows must be validated before stage completion.

### Stage 16 — Performance and Lazy Loading

**Status:** Planned.

Plugin loading remains eager through Stage 15.

Lazy loading may be introduced only after:

- Establishing a validated eager-loading baseline.
- Measuring startup performance.
- Verifying minimum-version compatibility.
- Evaluating dependencies and initialization order.
- Testing actual commands, mappings, events, and workflows.

Do not introduce lazy-loading complexity without measurable benefit.

### Stage 17 — nvim-spider

**Status:** Accepted; behavioral acceptance pending according to the supplied roadmap record.

Verify word and subword movement, punctuation handling, normal mode, visual mode, operator-pending behavior, and the `cw` remapping.

### Stage 18 — yanky.nvim

**Status:** Accepted; behavioral acceptance pending according to the supplied roadmap record.

Verify yank history, put operations, Snacks Picker integration, register behavior, clipboard behavior, and visual-mode paste regression tests.

### Stage 19 — git-conflict.nvim

**Status:** Accepted; behavioral acceptance pending according to the supplied roadmap record.

Verify conflict highlighting, navigation, ours/theirs/both/neither resolution, refresh, and quickfix behavior.

### Stage 20 — octo.nvim

**Status:** Accepted; runtime acceptance pending according to the supplied roadmap record.

Verify GitHub CLI availability, authentication, issue and pull-request workflows, and picker integration.

### Stage 21 — nvim-ts-autotag

**Status:** Accepted; tests reported as passed.

Verify supported filetypes, automatic tag closing, and tag renaming.

### Stage 22 — trouble.nvim

**Status:** Accepted; tests reported as passed.

Verify diagnostics, symbols, locations, quickfix, location lists, and TODO integration.

### Stage 23 — harpoon

**Status:** Accepted; behavioral acceptance pending according to the supplied roadmap record.

Verify file marking, menu behavior, navigation, persistence, and compatibility with project.nvim.

### Stage 24 — lualine.nvim

**Status:** Accepted; visual acceptance pending according to the supplied roadmap record.

Verify mode, Git information, diagnostics, inactive windows, colorscheme compatibility, and coexistence with other UI integrations.

### Stage 25 — bufferline.nvim

**Status:** Accepted; behavioral acceptance pending according to the supplied roadmap record.

The module exists in the repository but is currently disabled in `init.lua`.

Before activation, verify buffer navigation, selection, ordinal mappings, modified-buffer indicators, diagnostics, and coexistence with Lualine.

### Stage 26 — zen-mode.nvim

**Status:** Accepted; behavioral acceptance pending according to the supplied roadmap record.

Verify layout, toggle behavior, option restoration, and interaction with other UI and navigation workflows.

### Stage 27 — noice.nvim

**Status:** Accepted; tests reported as passed in the supplied roadmap record.

The module exists in the repository but is currently disabled in `init.lua`.

The accepted architecture retains native completion, notifications, input, and selection workflows.

Any future activation must verify command-line presentation, message history, LSP progress, and compatibility with existing UI integrations.

### Stage 28 — vim-illuminate

**Status:** Accepted; tests reported as passed.

Verify symbol-reference highlighting, provider behavior, mappings, and interaction with native LSP document highlighting.

### Stage 29 — Final Integration and Regression Testing

**Status:** Planned.

Consolidate accepted integrations and verify their behavior together.

Requirements include:

- Complete outstanding plugin acceptance tests.
- Verify shared dependencies and initialization order.
- Check keymap collisions.
- Test Git, navigation, editing, debugging, AI, and UI workflows.
- Run syntax, formatting, smoke, and regression checks.
- Verify compatibility with supported Neovim versions.
- Update architectural and plugin documentation.
- Remove unused or duplicate declarations.

This stage does not automatically admit additional plugins.

### Stage 30 — Performance and Lazy Loading

**Status:** Planned.

Measure startup and runtime behavior, introduce lazy loading only when justified, and validate that plugin commands, events, dependencies, and workflows remain reliable.

### Stage 31 — Release Preparation

**Status:** Planned.

Review documentation, dependency requirements, installation instructions, validation results, repository cleanliness, known limitations, and release notes.

New dependencies discovered during release preparation must follow the normal admission process.

## 9. Deferred, Optional, and Rejected Candidates

Candidates must remain clearly distinguished from accepted dependencies.

| Candidate | Current direction | Admission condition |
|---|---|---|
| Mason | Not selected as default external-tool manager | Reconsider only if a documented requirement outweighs the current dependency policy |
| nvim-web-devicons | Not selected | Require a concrete unmet functionality requirement |
| render-markdown.nvim | Optional alternative | Require a defined in-buffer rendering requirement |
| markdown-preview.nvim | Optional browser preview | Require independent dependency and workflow validation |
| mini.hipatterns | Candidate | Require a concrete requirement and roadmap assignment |
| Additional Markdown or PDF plugins | Future candidates | Evaluate when workflow requirements are defined |

Official upstream references for the deferred candidates:

- [nvim-web-devicons](https://github.com/nvim-tree/nvim-web-devicons)
- [render-markdown.nvim](https://github.com/MeanderingProgrammer/render-markdown.nvim)
- [markdown-preview.nvim](https://github.com/iamcco/markdown-preview.nvim)
- [mini.hipatterns](https://github.com/echasnovski/mini.nvim)
- [Mason](https://github.com/mason-org/mason.nvim)

The following distinctions are important:

- `neotest` has a configuration module in the repository and is loaded by the current `init.lua`. It must not be described as an unimplemented or absent integration.
- `bufferline` has a configuration module but is disabled in the current startup file.
- `noice` has a configuration module but is disabled in the current startup file.
- `mini.hipatterns`, `render-markdown.nvim`, and `markdown-preview.nvim` are not represented by corresponding plugin modules in the supplied repository tree. They must not be described as implemented.
- `nvim-lspconfig` is an accepted LSP integration, not a replacement for Neovim's native LSP configuration and activation APIs.

A deferred or optional candidate is not automatically approved for installation.

## 10. Keymap and Integration Ownership

Keymaps are part of the plugin integration architecture and must have clear ownership.

The following rules apply:

- Shared mappings belong in `lua/config/keymaps.lua`.
- Language-specific mappings belong in the corresponding language modules.
- Buffer-local mappings should be used when functionality depends on an attached buffer or language server.
- Plugin-specific mappings must not silently replace existing workflows.
- Existing leader-key namespaces should be preserved.
- Check mapping collisions before introducing new mappings.
- Verify mappings using `:verbose nmap` or `:verbose xmap`.
- Test mapped behavior independently from mapping registration.

Plugin modules should not unnecessarily duplicate centralized keymap definitions.

When a plugin provides its own default mappings, explicitly decide whether to retain, disable, or replace them.

## 11. Testing and Behavioral Acceptance

Plugin validation must cover the actual functionality expected from the integration.

Depending on the plugin, validation may include:

- Installation and availability.
- Configuration module loading.
- Dependency verification.
- Health checks.
- API and version compatibility.
- Command and keymap registration.
- Event and initialization behavior.
- Interactive workflows.
- Cross-plugin integration.
- Regression testing.

Examples:

| Plugin category | Required behavioral verification |
|---|---|
| Completion | Completion sources, selection, confirmation, and snippet expansion |
| Navigation | Search, selection, motion, and project behavior |
| Formatting | Formatting actual buffers with configured external tools |
| LSP | Server startup, attachment, diagnostics, and language features |
| Tree-sitter | Parser availability, parsing, and highlighting |
| Debugging | Launch, attach, breakpoints, stepping, inspection, and termination |
| Git | Hunk operations, diff views, and conflict resolution |
| UI | Visual behavior, window interactions, and state restoration |
| Sessions | Explicit save, restore, and delete workflows |
| AI | Provider communication and actual interactive requests |

A successful plugin load does not prove that its functionality works.

A registered mapping does not prove that the mapped operation succeeds.

A completed implementation does not prove that a roadmap stage is accepted.

Behavioral acceptance must be supported by appropriate testing evidence.

## 12. Repository Verification Procedure

Before changing an inventory entry or roadmap status, inspect the actual repository.

Use the following verification sequence:

1. Confirm that the plugin specification exists.
2. Confirm that its configuration module exists.
3. Determine whether the module is loaded, conditionally loaded, or disabled in `init.lua`.
4. Inspect shared and external dependency requirements.
5. Verify the upstream repository and plugin identity.
6. Run applicable syntax, formatting, and static-analysis checks.
7. Run normal startup and relevant smoke tests.
8. Perform interactive testing where headless validation is insufficient.
9. Check mappings, commands, events, and integration boundaries.
10. Verify that existing functionality has not regressed.
11. Update the inventory, roadmap, and relevant documentation.

Do not infer plugin installation from an inventory entry.

Do not infer active configuration from a module's presence.

Do not infer behavioral acceptance from successful startup.

### 12.1 Documentation consistency

The inventory must remain consistent with the following documents:

| Document | Responsibility |
|---|---|
| `README.md` | Project overview and user-facing summary |
| `Contributing.md` | Contribution and validation expectations |
| `docs/architecture/architecture.md` | Architectural principles and module boundaries |
| `docs/architecture/roadmap.md` | Stage assignments and acceptance status |
| `docs/architecture/dependencies.md` | External tools and dependency requirements |
| `docs/architecture/Keymap-test.md` | Keymap verification |
| `docs/architecture/plugin-inventory.md` | Plugin selection and integration status |
| `docs/plugins/plugin-policy.md` | Plugin admission and lifecycle policy |
| `docs/plugins/` | Plugin-specific implementation and testing documentation |

When a plugin is added, removed, replaced, disabled, or materially reconfigured, update the relevant documentation.

Documentation must describe the actual implementation rather than planned or assumed behavior.

## 13. Maintenance Rules

The plugin inventory is a maintained architectural document.

Review it whenever:

- A plugin is introduced or removed.
- A plugin is replaced.
- A shared dependency changes.
- A plugin's responsibility changes.
- A module is activated or disabled.
- A roadmap stage changes.
- A compatibility requirement changes.
- Behavioral acceptance is completed or invalidated.
- An upstream repository changes ownership or availability.

Do not retain obsolete plugin decisions as if they still represent the active architecture.

Do not mark optional integrations as active merely because their configuration modules exist.

Do not mark future roadmap work as implemented prematurely.

Keep upstream repository references accurate and remove links that no longer identify the intended project.

## 14. Final Policy

The project admits plugins because they provide a justified architectural benefit, not because they are popular or convenient to install.

The preferred architecture remains:

- Native Neovim capabilities first.
- Explicit plugin management through `vim.pack`.
- Clear module ownership.
- Minimal and justified dependencies.
- Predictable initialization.
- Independent language and plugin responsibilities.
- Verified upstream repository references.
- Evidence-based plugin admission and retirement.
- Behavioral verification before stage completion.

**Every plugin must justify its place in the configuration. Every integration must have a clear owner. Every acceptance claim must be supported by evidence.**
