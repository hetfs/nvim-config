# Architecture

## Purpose

`nvim-config` is a native-first, modular Neovim configuration built incrementally around Neovim's built-in capabilities.

Its architecture prioritizes:

- A small and predictable startup foundation.
- Clear boundaries between configuration, plugins, language packs, and external dependencies.
- Explicit plugin admission and provisioning.
- Reusable shared behavior without unnecessary abstractions.
- Deliberate state changes and user-controlled workflows.
- Incremental implementation with stage-by-stage validation.

> **Minimum installation. Compose the rest.**

The objective is to maintain a configuration that remains understandable as it grows. Each architectural layer has a defined responsibility. Implementation status is kept distinct from successful loading, behavioral verification, and formal stage completion.

## Design Principles

### 1. Native-first

Prefer Neovim's built-in capabilities when they adequately satisfy a requirement.

Examples include:

- Native options and key mappings.
- Autocommands and autocmd groups.
- Native LSP configuration and activation APIs.
- Native editing and navigation workflows.
- `vim.pack` for plugin management.
- Native APIs for interacting with buffers, windows, and other editor state.

External plugins should be introduced only when they provide a meaningful capability that justifies their maintenance cost and dependencies.

Using a plugin does not automatically justify introducing another abstraction around functionality Neovim already provides.

### 2. Explicit plugin admission

A plugin is not installed merely because it appears in documentation, an inventory, or a future-stage plan.

**Approval is not installation.**

Each plugin must be evaluated against project requirements, native alternatives, maintenance considerations, dependencies, and its intended roadmap stage.

A documented candidate is not necessarily approved, installed, initialized, or validated.

Plugin provisioning and plugin initialization are separate concerns. A provisioned plugin must not be assumed operational until its setup and required behavior have been verified.

See [Plugin Policy](../plugins/plugin-policy.md) and [Plugin Inventory](../plugins/plugin-inventory.md).

### 3. Modular configuration

Configuration responsibilities are separated into focused Lua modules.

- `init.lua` coordinates startup.
- `lua/config/` contains core configuration and shared behavior.
- `lua/plugins/` contains plugin provisioning and plugin-specific configuration.
- `lua/langs/` contains project-owned language packs and language-specific extensions.
- `lua/lsp/` contains server-specific configuration.
- `scripts/` contains project validation, testing, and platform-specific tooling.
- `docs/` contains architecture, decisions, maintenance, language, plugin, and platform documentation.

Modules should have clear responsibilities, avoid unnecessary coupling, and remain independently understandable and testable.

A module should not duplicate responsibilities already owned by another architectural layer.

### 4. Predictable startup

The startup configuration should remain small and explicit.

The project uses direct `require()` calls in `init.lua` rather than a generic module loader. Required modules should load through an identifiable startup path, and failures should remain visible instead of being silently swallowed.

Lazy-loading is not introduced prematurely.

The configuration retains explicit plugin provisioning and eager loading through Stage 15. Stage 16 is reserved for evaluating whether lazy-loading is justified by measured performance, implementation requirements, and verified behavior.

The presence of plugin modules or future performance plans does not imply that automatic lazy-loading is part of the current startup architecture.

### 5. Incremental development

The configuration is developed through an authoritative 31-stage roadmap maintained in:

`docs/architecture/roadmap.md`

Each stage defines its scope, implementation requirements, dependencies, and validation expectations.

Work should follow the active stage's scope and dependencies. Independent work may proceed where the roadmap permits, but implementation must not be confused with stage completion.

Stage status must distinguish:

- Planned work.
- Implemented functionality.
- Successful module loading.
- Successful automated checks.
- Behavioral or interactive acceptance.
- Formal stage completion.

An implemented feature is not automatically a completed stage.

### 6. External dependency separation

Neovim plugins and external executables are separate dependency categories.

Tools such as language servers, formatters, linters, debuggers, Git utilities, and compilers should be installed and managed outside Neovim's plugin manager unless a documented decision establishes otherwise.

The project does not adopt Mason as its default external-tool installation mechanism.

`vim.pack` manages Neovim plugins. It does not replace operating-system package management or the project's external dependency provisioning scripts.

See [External Tools](external-tools.md).

### 7. Explicit state changes

Operations that change user state should be intentional and understandable.

Examples include Git hunk operations, project navigation, and session management.

Automatic behavior should be introduced only when its scope and consequences are justified.

Session saving and restoration remain explicit. Automatic session reads and writes are disabled unless a future architectural decision establishes a different policy.

## Runtime Requirements

- **Minimum supported version:** Neovim 0.12.0.
- **Compatibility baseline:** Neovim 0.12.
- **Recorded Windows validation:** Neovim 0.12.6 where applicable.
- **Future target:** Neovim 0.13, after compatibility has been tested.

The configuration should check the minimum supported version before loading version-dependent modules.

Validation must use the supported baseline rather than assuming that behavior on a newer development build guarantees compatibility with the minimum version.

Windows validation must not be presented as proof of Linux or macOS compatibility.

## Repository Structure

The repository is organized around configuration, language support, plugins, documentation, and project tooling.

```text
nvim-config/
├── init.lua
├── lua/
│   ├── config/
│   │   ├── dap/
│   │   └── formatters/
│   ├── langs/
│   │   ├── c/
│   │   ├── cpp/
│   │   ├── lua/
│   │   ├── markdown/
│   │   └── sql/
│   ├── lsp/
│   │   └── servers/
│   └── plugins/
│       └── neotest/
├── docs/
│   ├── architecture/
│   ├── decisions/
│   ├── languages/
│   ├── maintenance/
│   ├── platforms/
│   └── plugins/
└── scripts/
    ├── fixtures/
    ├── linux/
    ├── markdownlint/
    ├── smoke-tests/
    ├── tests/
    └── windows/
```

The tree highlights architectural boundaries. It is not an exhaustive inventory of individual modules or scripts.

## Startup Architecture

The top-level `init.lua` is the startup coordinator. It should perform only the work needed to establish a predictable configuration environment and load required modules.

The startup contract is:

1. Resolve the configuration root.
2. Add the configuration root to Neovim's runtime path where required.
3. Check the minimum supported Neovim version.
4. Load required core and feature modules directly.
5. Allow required-module failures to remain visible.

The core configuration modules include:

| Module | Responsibility |
|---|---|
| `lua/config/options.lua` | Native Neovim options |
| `lua/config/keymaps.lua` | Centralized user-facing key mappings |
| `lua/config/autocmds.lua` | Autocommands and lifecycle behavior |

Additional modules are integrated through the established startup and plugin configuration paths.

The startup file should retain direct module loading. The project does not require a generic loader, a separate `lua/config/init.lua`, or a failure-isolating abstraction merely to load these modules.

As additional stages are implemented, their integration should preserve this explicit startup contract.

## Configuration Boundaries

### `init.lua`

Owns startup coordination, version validation, runtime-path setup, and direct module loading.

It should not become a general-purpose container for options, mappings, autocommands, or plugin implementation details.

### `lua/config/`

Owns core Neovim configuration and shared behavior.

The current structure includes modules for:

- Native options and autocommands.
- Centralized key mappings.
- AI-related configuration.
- CMake workflows.
- Filetype configuration.
- Formatting.
- JavaScript workflows.
- Language and feature activation.
- LSP behavior.
- Restart behavior.
- Rust workflows.
- Snacks configuration.
- DAP initialization and adapter configuration.
- Formatter-specific integrations.

The `dap/` subdirectory contains shared debugging configuration:

```text
lua/config/dap/
├── adapters.lua
├── lua.lua
└── setup.lua
```

The `formatters/` subdirectory contains formatter-specific integrations:

```text
lua/config/formatters/
├── powershell_formatter.lua
└── shell_formatter.lua
```

Shared behavior should be implemented once where practical.

Plugin-specific modules should delegate to the appropriate configuration module rather than creating duplicate mapping, lifecycle, or setup definitions.

### `lua/plugins/`

Owns plugin provisioning, initialization, and plugin-specific behavior.

The project uses Neovim's native `vim.pack` API.

The directory contains individual plugin configuration modules and a dedicated `neotest/` subdirectory for its related configuration.

Current plugin configuration areas include:

- **Completion:** `blink.cmp`, `blink-edit`, `friendly-snippets`, and `mini.pairs`.
- **LSP:** `nvim-lspconfig` and `lazydev.nvim`.
- **Formatting:** Conform.
- **Debugging:** DAP plugins and their shared integration.
- **Git:** Gitsigns, Diffview, Git Conflict, and Octo.
- **Navigation and search:** FZF Lua, Flash, Harpoon, and Snacks.
- **Editing:** Mini modules, Dial, Spider, Yanky, and Better Escape.
- **Appearance and interface:** Bufferline, Lualine, Noice, Which-Key, and other interface-related modules.
- **Development tools:** CodeCompanion, Neotest, Ansible, Chezmoi, Docker, and other admitted integrations.

This list describes configuration areas represented in the repository. It does not establish that every listed plugin is equally validated or that its external dependencies are installed.

Specific architectural boundaries include:

- **Gitsigns:** Supplies Git change indicators and hunk-related workflows. User-facing mappings are registered through the central keymap module.
- **project.nvim:** Supplies project root detection and project navigation.
- **mini.nvim:** Is installed once as a shared repository; individual Mini modules are configured according to their respective stages.
- **mini.sessions:** Provides explicit session operations through the shared Mini installation.
- **Snacks:** Uses the established shared setup path, with feature-specific configuration separated where appropriate.
- **Snacks Picker and fzf-lua:** Remain independent tools with their own configuration and mappings.
- **nvim-lspconfig:** Supplies maintained language-server definitions.
- **lazydev.nvim:** Provides Lua development context through its dedicated plugin module.
- **CodeCompanion:** Provides AI-assisted development functionality through its dedicated plugin configuration.
- **DAP plugins:** Provide debugging capabilities through the shared DAP architecture and language-specific integrations.

The presence of a Lua file under `lua/plugins/` is not, by itself, authorization to install its plugin.

Plugin modules should not imply that installing a plugin also installs its external executables, language servers, adapters, or other system dependencies.

### `lua/langs/`

Owns project-specific language packs and language-specific extensions.

The language-pack boundary separates language-specific declarations from shared LSP lifecycle behavior, plugin provisioning, and external dependency management.

The current structure contains root-level language modules and nested language-specific modules.

Root-level modules include:

```text
lua/langs/
├── css.lua
├── data.lua
├── docker.lua
├── go.lua
├── html.lua
├── init.lua
├── javascript.lua
├── latex.lua
├── lua.lua
├── markdown.lua
├── mdx.lua
├── powershell.lua
├── python.lua
├── rust.lua
├── shell.lua
├── sql.lua
└── typescript.lua
```

Nested language-specific extensions include:

```text
lua/langs/
├── c/
│   ├── c.lua
│   └── dap.lua
├── cpp/
│   ├── cpp.lua
│   └── dap.lua
├── lua/
│   └── dap.lua
├── markdown/
│   ├── lint.lua
│   ├── mermaid.lua
│   └── toc.lua
└── sql/
    └── lint.lua
```

The root-level language modules provide the language-pack entry points. Nested modules provide additional capabilities where a language requires more than its primary declaration.

The architecture should preserve this distinction rather than treating every file under `lua/langs/` as an independent language pack.

#### Language-pack discovery

`lua/langs/init.lua` is responsible for discovering and coordinating project-owned language packs.

Discovery must be restricted to this repository's own `lua/langs/` directory.

It must not treat arbitrary `langs/` modules elsewhere on Neovim's runtime path as project-owned packs.

Discovery should be deterministic so the registry processes packs in a predictable order.

The registry coordinates declarations provided by discovered packs. It should distinguish configured servers from missing or unknown server configurations and avoid repeated setup effects when initialization is invoked more than once.

#### Language-pack contract

A language pack declares the language-server names it supports and any server-specific configuration overrides required by the project.

Language-specific extensions may also provide debugging, linting, formatting, or other capabilities when those features are admitted in their designated stages.

The registry coordinates language-server configuration and activation.

A language pack should remain focused on its language-specific requirements rather than independently reimplementing shared LSP lifecycle behavior.

See [Language Support](language-support.md), [Adding a Language](adding-a-language.md), and [Language Pack Decisions](../decisions/language-packs.md).

#### Lua language support

The Lua language pack is maintained in:

`lua/langs/lua.lua`

LuaLS is an external language-server executable and must be available on `PATH`.

Its installation and updates are managed outside Neovim's plugin manager.

The LuaLS project-specific settings include:

- LuaJIT runtime.
- `vim` recognized as a global for diagnostics.
- `workspace.checkThirdParty = false`.
- Telemetry disabled.

The language pack uses Neovim's native LSP configuration and activation interfaces.

#### Lua development environment

`lazydev.nvim` is the project's Lua development enhancement.

Its implementation belongs to the dedicated plugin configuration:

`lua/plugins/lazydev.lua`

Lazydev provides LuaLS with development context for Neovim APIs and installed plugin libraries.

Its responsibilities include:

- Improving LuaLS awareness of Neovim APIs.
- Providing relevant Lua library definitions.
- Discovering plugin libraries used by the configuration.
- Improving completion, documentation, and type information while developing Lua modules.

Lazydev does not install LuaLS, replace the Lua language pack, or independently activate the Lua language server.

The project does not use `neodev.nvim` or `neoconf.nvim` as part of this architecture.

LuaLS configuration and activation remain owned by the language-pack and native LSP architecture.

### `lua/lsp/`

Owns server-specific configuration modules.

The current structure is:

```text
lua/lsp/
└── servers/
    ├── clangd.lua
    ├── emmet.lua
    ├── marksman.lua
    └── vtsls.lua
```

This layer is distinct from both language-pack declarations and shared LSP lifecycle behavior.

Its purpose is to keep server-specific configuration in dedicated modules rather than placing all server details in the startup coordinator or duplicating them across language packs.

#### Server-definition and activation boundary

`nvim-lspconfig` provides maintained server definitions.

Neovim's native `vim.lsp.config()` and `vim.lsp.enable()` APIs remain the interfaces used to configure and activate language servers.

Language packs should apply only the overrides needed by this project.

They must not independently duplicate maintained server defaults such as `cmd`, `filetypes`, or `root_markers` without a demonstrated need.

This avoids unnecessary configuration drift and lets maintained server definitions provide their intended defaults.

Overrides remain appropriate when the project has a specific requirement that those defaults do not satisfy.

The legacy `require("lspconfig")` configuration interface is not part of this architecture.

#### LSP lifecycle and keymaps

Shared LSP attachment behavior remains configuration-owned.

The configuration registers an `LspAttach` autocmd and delegates buffer-local mapping registration to `lua/config/keymaps.lua`.

The `gd` and `gD` mappings remain buffer-local and are installed when an LSP client attaches to a buffer.

Their responsibilities are:

- `gd` — go to definition.
- `gD` — go to declaration.

Language packs should not independently register duplicate attachment autocmds or redefine these shared mappings.

Automated tests should validate pack discovery, declarations, server configuration, and registry behavior.

Interactive verification must separately confirm that the external language-server executable is available, that the server actually attaches to the intended buffers, and that expected language features work.

The language-pack registry does not imply that completion, snippets, formatting, linting, debugging, Mason, or lazy-loading are automatically included in the LSP foundation.

These remain separate decisions governed by the roadmap.

See [LSP Architecture](lsp.md) and [LSP Configuration Decisions](../decisions/lsp-configuration.md).

## DAP Architecture

Debug Adapter Protocol support is organized around shared configuration and language-specific extensions.

The shared DAP configuration belongs under:

`lua/config/dap/`

Its current modules are:

| Module | Responsibility |
|---|---|
| `adapters.lua` | Shared adapter registration |
| `lua.lua` | Shared Lua debugging configuration |
| `setup.lua` | DAP setup and shared initialization |

Language-specific debugging configuration belongs under `lua/langs/`.

The current integrations are:

- `lua/langs/lua/dap.lua`
- `lua/langs/c/dap.lua`
- `lua/langs/cpp/dap.lua`

The shared configuration should not absorb language-specific adapter settings.

Language packs should not independently duplicate common DAP initialization or adapter registration.

DAP mappings remain centralized in `lua/config/keymaps.lua`.

Debugging dependencies such as debug adapters, runtimes, compilers, and debugger executables are external dependencies unless explicitly documented otherwise.

A configured adapter does not prove that its executable is installed or that an interactive debugging session works.

DAP validation must distinguish configuration loading, adapter availability, successful attachment, and actual debugging behavior.

See [DAP Configuration](../plugins/debugging/dap-configuration.md).

## Git, Project Navigation, and Sessions

These workflows have separate responsibilities and dependency boundaries.

### Git integration

Git is an external executable and a core dependency for Git-based workflows.

Gitsigns integrates Git change information into Neovim and provides hunk-related actions.

It does not install Git.

User-facing Gitsigns mappings are registered centrally in `lua/config/keymaps.lua` and are buffer-local when Gitsigns attaches.

The presence of Git and Gitsigns does not by itself prove that every Git workflow has been configured or tested.

See [Git Integration](git-integration.md) and [Git Recovery](../maintenance/git-recovery.md).

### Project root detection

`project.nvim` provides project root detection and project navigation.

Project detection can use Git-related markers and other configured root indicators.

The plugin does not install Git or other external tools.

Project root detection must remain distinct from automatic working-directory changes.

The current configuration disables automatic directory changes, so identifying a project root does not imply that Neovim's working directory changes automatically.

Project detection and navigation must be verified through the actual configured workflow.

### Session management

`mini.sessions` uses the existing shared `mini.nvim` installation.

It does not require a second installation of the shared repository.

The current configuration provides explicit session save, restore, and delete operations.

Automatic session reads and writes are disabled.

Session management is separate from project root detection and Git integration.

A saved session does not guarantee that external tools are installed or that a language server will successfully attach when the session is restored.

### Optional terminal integrations

Lazygit is an optional external terminal application, not a Neovim plugin and not a core dependency.

If a Lazygit mapping is provided, it must check whether the `lazygit` executable is available before attempting to launch it.

If the executable is missing, the configuration should display a clear warning.

Git and Neovim plugins must not be treated as installers for Lazygit.

## Plugin Management

The project uses Neovim's native `vim.pack` plugin manager.

Plugin decisions follow these rules:

- Prefer native functionality when it is sufficient.
- Evaluate plugins individually and admit them explicitly.
- Avoid duplicate installations of shared plugin repositories.
- Keep plugin setup and external executable installation conceptually separate.
- Preserve explicit plugin provisioning and initialization.
- Avoid premature lazy-loading.
- Document material architectural decisions and rejected alternatives when they affect future work.

The project does not use `lazy.nvim` as its plugin manager.

Plugin provisioning should remain identifiable in the relevant plugin modules.

Plugin setup should occur through the established startup path, with initialization order respected where dependencies exist.

The project should not introduce an additional generic plugin-management abstraction unless a concrete architectural requirement justifies it.

## Keymap Policy

User-facing mappings are centralized in `lua/config/keymaps.lua` wherever practical.

Mappings should:

- Have a clear purpose.
- Include a meaningful `desc` where supported and appropriate.
- Avoid conflicts with established native behavior.
- Be validated against the intended mode and workflow.

Plugin-specific actions may require plugin APIs, but their user-facing mappings should remain centralized where the design permits.

Gitsigns mappings are buffer-local and registered when the plugin attaches to a buffer.

Session mappings invoke explicit save, restore, and delete operations.

Project navigation remains separate from fzf-lua's picker-resume workflow.

Snacks Picker and fzf-lua configuration and mappings must remain independent.

LSP mappings follow the same policy.

The shared `LspAttach` handler requests buffer-local mappings from `lua/config/keymaps.lua` rather than defining separate copies in individual language packs.

DAP mappings also follow the central mapping policy.

Native functionality should not be redundantly redefined merely because it is available.

See [Keymaps](keymaps.md).

## Dependency Policy

Dependencies should be introduced only when required by the active stage.

The project distinguishes between:

1. Neovim itself.
2. External executables and system tools.
3. Neovim plugins.
4. Language-server executables and parser dependencies.
5. Debug adapters and their runtime dependencies.
6. Optional integrations and providers.

The dependency documentation should identify the purpose and installation expectations of relevant tools.

Platform-specific setup instructions belong in the appropriate installation documentation or scripts.

Installing a plugin must not be treated as equivalent to installing the external executable it depends on.

Examples:

- Git is installed and managed outside Neovim's plugin manager.
- `fd` supports file discovery.
- `rg` (ripgrep) supports content search.
- `fzf` provides fuzzy selection for compatible workflows such as fzf-lua.
- A compiler and the required Tree-sitter CLI support parser-related build workflows.
- LuaLS is an external language-server executable.
- Lazydev improves Lua development context; it does not install or manage LuaLS.
- Debug adapters and their required runtimes are external dependencies unless explicitly documented otherwise.
- Lazygit is an optional external terminal application.
- `nvim-lspconfig` supplies maintained server definitions.
- Neovim's native LSP APIs configure and activate servers.
- Language packs declare supported servers and project-specific overrides.
- Mason is not part of the default configuration.

The dependency inventory must distinguish required tools, optional tools, plugin dependencies, and platform-specific requirements.

See [External Tools](external-tools.md).

## Scripts and Project Tooling

The `scripts/` directory contains project-owned tooling for validation, smoke testing, platform-specific setup, and supporting development workflows.

Its organization includes:

```text
scripts/
├── fixtures/
├── linux/
├── markdownlint/
├── smoke-tests/
├── tests/
└── windows/
```

### Lua validation

`scripts/check-syntax.lua` provides the repository's Lua syntax-checking entry point.

Syntax validation is separate from runtime smoke tests and behavioral acceptance.

### Smoke tests

`scripts/smoke-tests/` contains startup and feature-oriented smoke tests.

The current files include:

- `smoke.lua`
- `smoke-javascript.lua`

Smoke tests validate selected runtime contracts. They do not establish that every plugin, language server, external executable, or interactive workflow is operational.

### Automated tests

`scripts/tests/` contains focused test modules for specific features.

The current test coverage includes C/C++ workflows and Rust configuration and tooling:

- C/C++ autocommands.
- C/C++ keymaps.
- C/C++ header and source switching.
- CMake build and execution workflows.
- CMake root detection and run workflows.
- Rust Clippy configuration.
- Rust edition configuration.
- Rust LSP configuration.
- Rust parser configuration.
- Rust root detection.

Test coverage should grow with implementation. A test's existence does not establish that it passes; validation results must be recorded separately.

### Fixtures

`scripts/fixtures/` contains supporting files for selected feature tests, including Spider motions and Todo Comments.

Fixtures should remain separate from production configuration modules.

### Markdown tooling

`scripts/markdownlint/` contains supporting Markdown linting and configuration-validation utilities.

Its current files include:

- `formatter.mjs`
- `json-formatter.mjs`
- `validate-config.mjs`

These scripts support documentation and linting workflows. They are not part of Neovim's runtime configuration.

### Windows tooling

`scripts/windows/` contains Windows dependency and tooling modules.

The Windows dependency entry point is:

`scripts/windows/win-depend.ps1`

The Windows scripts have a defined provisioning scope. A successful run must not be interpreted as proof that every optional language integration or external tool in the repository is installed.

The exact module responsibilities and execution order belong in the Windows installation and dependency documentation.

See [Windows Installation](../platforms/windows/installation.md) and [Windows Configuration](../platforms/windows/configuration.md).

### Linux tooling

`scripts/linux/` contains Linux-specific scripts.

Its current files include `bash-shell.sh` and `install.sh`.

Their responsibilities and supported use cases should be documented in the Linux installation documentation. Their presence does not, by itself, establish cross-platform compatibility or prove that every installation workflow has been validated.

See [Linux Installation](../platforms/linux/installation.md).

### Script boundaries

Project scripts are separate from Neovim's runtime configuration.

They should not be treated as plugins, and plugin provisioning should not be confused with operating-system dependency installation.

Script documentation should identify the entry point, platform, scope, prerequisites, and validation behavior of each supported workflow.

## Installation and Platform Boundaries

Installation and dependency provisioning are separate from Neovim's runtime configuration architecture.

Platform-specific installation procedures are maintained in the installation documentation and supporting scripts.

Relevant documentation includes:

- [Windows Installation](../platforms/windows/installation.md)
- [Windows Configuration](../platforms/windows/configuration.md)
- [Linux Installation](../platforms/linux/installation.md)
- [Rust Installation on Windows](../platforms/windows/rust-installation.md)

Windows dependency provisioning is handled through `scripts/windows/win-depend.ps1`. It is separate from manual configuration installation.

Installation procedures should validate prerequisites and existing configuration state before making changes.

The installation process must not assume that installing the repository automatically installs every external tool required by every optional language or integration.

Platform support must be established through actual installation and runtime validation.

Windows validation does not establish Linux or macOS support.

Documentation should clearly identify supported platforms, minimum versions, external prerequisites, and remaining platform-specific limitations.

## Documentation Organization

Documentation is organized by purpose.

```text
docs/
├── architecture/
├── decisions/
├── languages/
├── maintenance/
├── platforms/
└── plugins/
```

### `docs/architecture/`

Contains architecture, language support, dependency, workflow, and roadmap documentation.

Examples include:

- `architecture.md`
- `adding-a-language.md`
- `external-tools.md`
- `git-integration.md`
- `keymaps.md`
- `language-support.md`
- `lsp.md`
- `restart.md`
- `roadmap.md`

### `docs/decisions/`

Records material architectural decisions and their rationale.

Current decision documents include:

- `language-packs.md`
- `lsp-configuration.md`

### `docs/languages/`

Contains language-specific support documentation.

Language documentation is organized by language or integration area, including C, C++, Docker, Go, JavaScript, Lua, Markdown, PowerShell, Python, Rust, Shell, web technologies, and data-language integrations.

### `docs/maintenance/`

Contains operational and repository-maintenance guidance.

The current directory includes Git recovery documentation.

### `docs/platforms/`

Contains platform-specific installation and configuration instructions.

The current documentation covers Linux and Windows, including Windows Rust toolchain installation.

### `docs/plugins/`

Contains plugin-specific documentation, testing guidance, and implementation notes.

Its current areas include AI integration, plugin policy and inventory, completion, debugging, syntax, and testing.

The architecture document explains responsibilities and boundaries. Decision records explain why significant choices were made. The roadmap establishes implementation order and status. Dependency documentation establishes external requirements. Installation documentation establishes supported installation procedures.

Documentation should describe established behavior rather than introduce new functionality by implication.

## Validation

Architecture changes must preserve the project's minimum supported version and explicit startup behavior.

Validation should grow alongside implementation and may include:

- Lua syntax checks.
- Formatting checks.
- Headless smoke tests for native configuration contracts.
- Plugin configuration checks appropriate to the active stage.
- Automated registry and module tests.
- External executable availability checks.
- Interactive verification for workflows that cannot be fully tested headlessly.
- CI checks as the hardening stage establishes them.

The repository uses:

`scripts/check-syntax.lua`

A passing syntax check does not prove that a mapping, plugin, language server, debugger, or interactive workflow behaves correctly.

Tests must match the claim being made.

For the language-pack registry, tests should verify that:

- Discovery is restricted to the project-owned directory.
- Pack declarations are processed deterministically.
- Server-specific overrides are applied as intended.
- Missing or unknown configurations are handled appropriately.
- Repeated initialization does not duplicate setup effects.

The existence of a server configuration does not prove that the external executable is available or that a server has attached to a buffer.

These conditions require separate verification.

Git workflows should be tested in a suitable repository.

Project navigation should be tested against representative root markers, including the configured behavior when automatic directory changes are disabled.

Session save and restore should be verified interactively, with explicit deletion tested carefully.

Optional executable integrations should be tested both when the executable is available and when it is missing.

DAP validation should distinguish configuration, adapter availability, successful attachment, and actual debugging behavior.

Visual and interactive features must receive appropriate behavioral acceptance rather than being considered complete merely because their modules load.

## Stage Boundaries and Roadmap

The authoritative implementation sequence consists of 31 stages.

Stage definitions, dependencies, scope, and status are maintained in:

`docs/architecture/roadmap.md`

The roadmap is the source of truth for stage status.

The current project state distinguishes the following categories:

| Stages | Current status |
|---|---|
| 01–03 | Complete |
| 04 | In progress |
| 05–09 | Complete |
| 10 | Implementation complete; interactive verification outstanding |
| 11 | Complete |
| 12 | In progress; closeout outstanding |
| 13 | Complete |
| 14 | In progress |
| 15 | Configuration implemented; formal acceptance pending |
| 16 | Reserved; scope not yet established |
| 17–20 | Implemented; behavioral/runtime acceptance outstanding |
| 21–22 | Complete |
| 23–26 | Implemented; behavioral/visual acceptance outstanding |
| 27–28 | Complete |
| 29–31 | Planned |

These statuses must be kept synchronized with the authoritative roadmap as implementation and validation progress.

### Stage 09: LSP and Lua Development

Stage 09 establishes the LSP and language-development foundation.

Its architecture includes:

- Native `vim.lsp.config()` and `vim.lsp.enable()` APIs.
- Maintained server definitions from `nvim-lspconfig`.
- Project-owned language-pack declarations.
- Server-specific configuration modules.
- Shared LSP attachment behavior.
- Centralized buffer-local LSP mappings.
- LuaLS configuration.
- Lazydev integration.
- External language-server dependency management.

Stage 09 is complete.

Completion and snippets, formatting and linting, debugging, Mason, and lazy-loading changes remain separate roadmap decisions.

### Stage 12: Git, Root, and Sessions

Stage 12 introduces Git integration, project root detection and navigation, and explicit session management.

Its implemented components include:

- Gitsigns.
- `project.nvim`.
- `mini.sessions` through the shared `mini.nvim` installation.
- Centralized mappings.
- Explicit session operations.
- Project detection without automatic working-directory changes.

Initial Git workflows, project navigation, session operations, and Neovim 0.12.6 smoke tests have been exercised.

Stage 12 remains in progress until its closeout requirements are reconciled.

These include documentation alignment, dependency records, keymap references, automated checks, remaining optional-tool verification, and investigation of outstanding headless project-detection warnings.

Implementation and initial verification do not by themselves establish formal stage completion.

### Stage 13: Language Packs

Stage 13 establishes the modular language-pack architecture and its language-specific integrations.

Its responsibilities include language-specific configuration, feature extensions, and separation of language concerns from shared configuration.

Stage 13 is complete.

### Stage 14: Debug Adapter Protocol

Stage 14 establishes the shared DAP architecture and language-specific debugging integrations.

Its implementation includes shared DAP initialization, adapter registration, language-specific configurations, centralized keymaps, and debugging UI lifecycle behavior.

Lua/OSV and C/C++ debugging integrations have been exercised.

Stage 14 remains in progress while remaining language integrations, dependency documentation, cross-platform validation, and formal acceptance are outstanding.

### Stage 15: CodeCompanion

Stage 15 covers the CodeCompanion integration and its associated configuration.

Its configuration implementation is complete, but formal acceptance remains pending.

### Stage 16: Performance and Loading Strategy

Stage 16 is reserved.

Its scope has not yet been established.

Any future lazy-loading decision must be supported by measured startup performance, explicit architectural justification, and compatibility testing.

It must not be treated as an existing feature or as a prerequisite for the earlier stages.

### Stages 17–28

These stages retain their individual definitions and validation requirements in the authoritative roadmap.

Implementation status must not be confused with behavioral, runtime, or visual acceptance.

Stages 17–20 and 23–26 have implementation in place but retain their respective acceptance requirements.

Stages 21–22 and 27–28 are complete.

### Stages 29–31

These stages remain planned.

Their scope and implementation must follow the authoritative roadmap rather than being inferred from existing plugin files or documentation candidates.

Future-stage candidates must not be represented as installed, implemented, or validated capabilities.

## Architectural Consistency

The following boundaries should remain consistent throughout the repository:

| Layer | Owns | Does not own |
|---|---|---|
| `init.lua` | Startup coordination and direct module loading | General configuration and plugin implementation |
| `lua/config/` | Shared configuration and lifecycle behavior | Plugin provisioning and language-specific declarations |
| `lua/plugins/` | Plugin provisioning and plugin-specific setup | External executable installation |
| `lua/langs/` | Language packs and language-specific extensions | Shared LSP lifecycle and plugin management |
| `lua/lsp/servers/` | Server-specific configuration | Language-pack discovery and shared attachment behavior |
| `scripts/` | Validation, testing, and platform tooling | Neovim runtime configuration |
| `docs/` | Architecture, decisions, instructions, and records | Implementation or validation by documentation alone |

Changes that cross these boundaries should have a clear architectural reason.

Shared behavior should have one identifiable owner. Language-specific behavior should remain with its language pack. External dependencies should remain separate from plugin provisioning. Validation claims should be supported by checks appropriate to the behavior being described.

## Summary

The architecture is intentionally explicit:

- A small startup coordinator.
- Direct module loading.
- Focused configuration boundaries.
- Native-first behavior.
- Controlled plugin admission through `vim.pack`.
- Eager loading until performance evaluation is justified.
- Separately managed external tools.
- Project-owned language packs.
- Dedicated server-specific configuration.
- Native LSP configuration and activation.
- Lazydev as the Lua development enhancement.
- Shared LSP and DAP lifecycle behavior.
- Centralized user-facing mappings.
- Intentional state changes.
- Explicit session management.
- Separate project scripts and validation tooling.
- Stage-based implementation and acceptance.
- Documentation that distinguishes implementation from verification.

The objective is not to reproduce another Neovim distribution's architecture.

It is to maintain a minimal, understandable, reproducible Neovim configuration that can grow without losing predictability.

> **Minimum installation. Compose the rest.**


