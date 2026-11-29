# Architecture

## Purpose

`nvim-config` is a native-first, modular Neovim configuration built incrementally around Neovim's built-in capabilities.

Its architecture prioritizes a small, reliable foundation, explicit plugin admission, predictable startup behavior, controlled dependency management, and stage-by-stage validation.

> **Minimum installation. Compose the rest.**

The guiding principle is to build the smallest reliable foundation, compose additional capabilities deliberately, and validate each stage before proceeding.

The architecture is designed to remain understandable as the configuration grows. Each module has a defined responsibility, external dependencies remain separate from Neovim plugins, and implementation status is distinguished from verified behavior and formal stage completion.

## Design Principles

### 1. Native-first

Prefer Neovim's built-in capabilities when they satisfy the requirement.

Examples include:

- Native options and key mappings.
- Autocommands and autocmd groups.
- Built-in LSP configuration and activation APIs.
- Native commenting mappings and editing workflows.
- `vim.pack` for plugin management.
- Native session and project-related workflows where they satisfy the requirement.

External plugins should provide a clearly justified capability rather than duplicate functionality that Neovim already supplies adequately.

Using an external plugin does not automatically justify introducing additional abstractions around functionality that Neovim already provides.

### 2. Explicit plugin admission

A plugin is not installed merely because it appears in documentation, an inventory, or a future-stage plan.

**Approval is not installation.**

Each plugin must be evaluated against the project's requirements, native alternatives, maintenance considerations, dependencies, and intended stage.

Installation occurs only when the plugin is explicitly admitted into the implementation.

A documented candidate is not necessarily approved, installed, initialized, or validated.

Plugin provisioning and plugin initialization must also remain distinguishable. A provisioned plugin should not be assumed to be operational until its setup and required runtime behavior have been verified.

### 3. Modular configuration

Configuration responsibilities are separated into focused Lua modules.

- `init.lua` coordinates startup.
- `lua/config/` contains core Neovim configuration and shared behavior.
- `lua/plugins/` contains plugin provisioning, initialization, and plugin-specific behavior.
- `lua/langs/` contains project-owned language packs and language-specific extensions.
- `lua/lsp/` contains server-specific configuration modules where appropriate.

Modules should have clear responsibilities, avoid unnecessary coupling, and remain easy to inspect and validate.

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

Each stage has a defined scope, implementation requirements, and validation expectations.

Work should remain within the active stage until its implementation and required checks are complete.

A later stage must not be used to justify unrelated changes to an earlier one without a concrete architectural reason.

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

### 7. Explicit state changes

Operations that change user state should be intentional and understandable.

Examples include Git hunk operations, project navigation, and session management.

Automatic behavior should be introduced only when its scope and consequences are justified.

In particular, session saving and restoration should remain explicit. Automatic session reads and writes are disabled unless a future architectural decision establishes a different policy.

## Runtime Requirements

- **Minimum supported version:** Neovim 0.12.0.
- **Current compatibility baseline:** Neovim 0.12.
- **Validated runtime:** Neovim 0.12.6 where applicable to recorded Windows testing.
- **Future target:** Neovim 0.13, after compatibility has been tested.

The configuration should check the minimum version before loading version-dependent modules.

Validation must use the supported baseline rather than assuming that behavior on a newer development build guarantees compatibility with the minimum version.

Windows validation must not be presented as proof of Linux or macOS compatibility.

## Startup Architecture

The top-level `init.lua` is the startup coordinator. It should perform only the work needed to establish a predictable configuration environment and load the required modules.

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
| `lua/config/autocmds.lua` | Autocommands and related lifecycle behavior |

Feature-specific modules are integrated through the established startup and plugin configuration paths.

The startup file should retain direct module loading. The project does not require a generic loader, a separate `lua/config/init.lua`, or a failure-isolating abstraction merely to load these modules.

As additional stages are implemented, their integration should preserve this explicit startup contract.

## Configuration Boundaries

### `init.lua`

Owns startup coordination, version validation, runtime-path setup, and direct module loading.

It should not become a general-purpose container for options, mappings, autocommands, or plugin implementation details.

### `lua/config/`

Owns core Neovim configuration and shared behavior.

Responsibilities include:

- Native options.
- Centralized user-facing mappings.
- Autocommands and lifecycle behavior.
- Shared LSP attachment behavior.
- Language and feature activation settings.
- Shared DAP initialization and adapter registration.
- Other configuration-wide behavior that should not be owned by an individual plugin or language pack.

Shared behavior should be implemented once where practical.

Plugin-specific modules should delegate to the appropriate configuration module rather than creating duplicate mapping or lifecycle definitions.

### `lua/plugins/`

Owns plugin provisioning, initialization, and plugin-specific behavior.

The project uses Neovim's native `vim.pack` API.

Plugin modules should have clear responsibilities. Multiple configuration files may be appropriate when they separate distinct features, but shared plugin setup should not be duplicated unnecessarily.

Examples include:

- **Gitsigns:** supplies Git change indicators and hunk-related workflows. Its buffer-local mappings are registered through the central keymap module.
- **project.nvim:** supplies project root detection and project navigation.
- **mini.nvim:** is installed once as a shared repository; individual Mini modules are configured according to their respective stages.
- **mini.sessions:** provides explicit session save, restore, and delete workflows through the shared Mini installation.
- **Snacks:** uses one shared setup path, with feature-specific configuration kept separate where appropriate.
- **Snacks Picker and fzf-lua:** remain independent tools with their own configuration and mappings.
- **nvim-lspconfig:** supplies maintained language-server definitions.
- **lazydev.nvim:** provides Lua development context through its dedicated `lua/plugins/lazydev.lua` module.
- **CodeCompanion:** provides AI-assisted development functionality through its dedicated plugin configuration.
- **DAP plugins:** provide debugging capabilities through the shared DAP architecture and language-specific integrations.

The presence of a Lua file under `lua/plugins/` is not, by itself, authorization to install its plugin.

Plugin modules should not imply that installing a plugin also installs its external executables, language servers, adapters, or other system dependencies.

### `lua/langs/`

Owns project-specific language packs and their language-specific configuration.

The language-pack boundary separates language-specific declarations from shared LSP lifecycle behavior, plugin provisioning, and external dependency management.

The current structure includes:

- Root-level language modules under `lua/langs/`.
- Nested language-specific feature modules under directories such as `lua/langs/c/`, `lua/langs/cpp/`, `lua/langs/lua/`, `lua/langs/markdown/`, and `lua/langs/sql/`.

Examples of root-level language modules include:

- `lua/langs/lua.lua`
- `lua/langs/python.lua`
- `lua/langs/rust.lua`
- `lua/langs/typescript.lua`
- `lua/langs/javascript.lua`
- `lua/langs/powershell.lua`

Nested modules provide additional language-specific capabilities where required.

#### Language-pack discovery

`lua/langs/init.lua` is responsible for discovering and coordinating project-owned language packs.

Discovery must be restricted to this repository's own `lua/langs/` directory.

It must not treat arbitrary `langs/` modules elsewhere on Neovim's runtime path as project-owned packs.

Discovery should be deterministic so the registry processes packs in a predictable order.

The registry is responsible for coordinating declarations provided by discovered packs. It should distinguish configured servers from missing or unknown server configurations and avoid repeated setup effects when initialization is invoked more than once.

#### Language-pack contract

A language pack declares the language-server names it supports and any server-specific configuration overrides required by the project.

Language-specific extensions may also provide debugging, linting, formatting, or other capabilities when those features are admitted in their designated stages.

The registry coordinates language-server configuration and activation.

A language pack should remain focused on its language-specific requirements rather than independently reimplementing shared LSP lifecycle behavior.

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

Its implementation belongs exclusively to:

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

### DAP Architecture

Debug Adapter Protocol support is organized around shared configuration and language-specific extensions.

The shared DAP configuration belongs under:

`lua/config/dap/`

Its responsibilities include:

- Shared DAP initialization.
- Adapter registration.
- Common setup behavior.
- Shared debugging UI lifecycle and integration.

Language-specific debugging configuration belongs under:

`lua/langs/`

Examples include:

- `lua/langs/lua/dap.lua`
- `lua/langs/c/dap.lua`
- `lua/langs/cpp/dap.lua`

The shared configuration should not absorb language-specific adapter settings.

Language packs should not independently duplicate common DAP initialization or adapter registration.

DAP mappings remain centralized in `lua/config/keymaps.lua`.

Debugging dependencies such as debug adapters, runtimes, compilers, and debugger executables are external dependencies unless explicitly documented otherwise.

A configured adapter does not prove that its executable is installed or that an interactive debugging session works.

DAP validation must distinguish configuration loading, adapter availability, successful attachment, and actual debugging behavior.

## Git, Project Navigation, and Sessions

These workflows have separate responsibilities and dependency boundaries.

### Git integration

Git is an external executable and a core dependency for Git-based workflows.

Gitsigns integrates Git change information into Neovim and provides hunk-related actions.

It does not install Git.

User-facing Gitsigns mappings are registered centrally in `lua/config/keymaps.lua` and are buffer-local when Gitsigns attaches.

The presence of Git and Gitsigns does not by itself prove that every Git workflow has been configured or tested.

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

The Windows dependency setup scripts have a defined scope.

Tools outside that scope must be installed and verified separately rather than assumed to be covered by a successful script run.

The dependency inventory must distinguish required tools, optional tools, plugin dependencies, and platform-specific requirements.

## Installation and Platform Boundaries

Installation and dependency provisioning are separate from Neovim's runtime configuration architecture.

The Windows installation and dependency procedures are maintained through the project's scripts and installation documentation.

Installation scripts should validate prerequisites and existing configuration state before making changes.

The installation process must not assume that installing the repository automatically installs every external tool required by every optional language or integration.

Platform support must be established through actual installation and runtime validation.

Windows validation does not establish Linux or macOS support.

Documentation should clearly identify supported platforms, minimum versions, external prerequisites, and any remaining platform-specific limitations.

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
- Shared LSP attachment behavior.
- Centralized buffer-local LSP mappings.
- LuaLS configuration.
- Lazydev integration through `lua/plugins/lazydev.lua`.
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

## Documentation and Architectural Consistency

Architecture documentation should describe the implementation and its established boundaries rather than introduce new functionality by implication.

The following documentation areas must remain consistent:

- `README.md` — project overview, installation entry points, and supported capabilities.
- `docs/architecture/roadmap.md` — authoritative stage definitions and statuses.
- `docs/architecture/dependencies.md` — external tools, plugin dependencies, and installation expectations.
- `docs/architecture/win-install.md` — Windows installation and dependency procedures.

The architecture document explains responsibilities and boundaries.

The roadmap establishes implementation order and status.

The dependency documentation establishes external requirements.

The installation documentation establishes supported installation procedures.

A capability should not be described as fully supported merely because its configuration module exists.

Documentation updates and validation evidence are part of stage closeout where required.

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
- Native LSP configuration and activation.
- Lazydev as the Lua development enhancement.
- Shared LSP and DAP lifecycle behavior.
- Centralized user-facing mappings.
- Intentional state changes.
- Explicit session management.
- Stage-based implementation and validation.
- Documentation that distinguishes implementation from acceptance.

The objective is not to reproduce another Neovim distribution's architecture.

It is to maintain a minimal, understandable, reproducible Neovim configuration that can grow without losing predictability.

> **Minimum installation. Compose the rest.**
