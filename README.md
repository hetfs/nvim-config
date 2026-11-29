# nvim-config

A native-first, modular Neovim configuration built incrementally around Neovim's built-in capabilities.

> **Minimum installation. Compose the rest.**

The project prioritizes minimal installation, explicit plugin evaluation, reproducible setup, and stage-by-stage validation. It uses Neovim's native plugin manager and APIs wherever practical, introducing external plugins only when they provide a clear architectural benefit.

## Table of Contents

- Overview
- Requirements
- Installation
- Language Support
- Architecture and Design Principles
- Core Workflows
- Roadmap and Project Status
- Validation
- Plugin Policy
- Documentation
- Contributing
- License

## Overview

`nvim-config` is a standalone Neovim configuration designed around a modular, native-first architecture.

Its primary objectives are:

- Minimize external dependencies.
- Prefer built-in Neovim functionality.
- Keep configuration modules focused and maintainable.
- Introduce plugins through explicit architectural evaluation.
- Separate Neovim plugins from external executables.
- Validate features through automated and interactive testing.
- Maintain clear implementation and acceptance criteria.

The configuration uses Neovim's native `vim.pack` for plugin management rather than traditional plugin managers such as `lazy.nvim`.

## Requirements

### Core requirements

- [Neovim](https://neovim.io/doc/install/) 0.12.0 or later.
- [Git](https://git-scm.com/).
- [fd](https://github.com/sharkdp/fd) for file and directory discovery.
- [fzf](https://github.com/junegunn/fzf) for the independent `fzf-lua` fuzzy-finding workflow.
- [ripgrep](https://github.com/BurntSushi/ripgrep) (`rg`) for content-search workflows.

<details>
<summary><strong>External tools</strong></summary>

Additional executables depend on the language packs and workflows being used.

Examples include:

| Category        | Dependencies                                                                                                |
| --------------- | ----------------------------------------------------------------------------------------------------------- |
| Data formats    | YAML Language Server, JSON Language Server, Prettier, `jq`, and Taplo. `jq-lsp` is optional.                |
| Lua             | Lua Language Server and StyLua                                                                              |
| Python          | `ty` and Ruff                                                                                               |
| Tree-sitter     | Tree-sitter CLI, GNU tar, cURL, and a compatible C compiler                                                 |
| C/C++ debugging | LLVM `lldb-dap` and a compatible compiler toolchain                                                         |
| Other languages | Language servers, formatters, linters, runtimes, and debuggers required by the corresponding language packs |

Neovim plugins do not automatically install these external executables. Manage them separately using the documented installation procedures.

See Dependencies for installation policies, dependency details, and verification procedures.

</details>

## Installation

`nvim-config` requires **Neovim 0.12.0 or later** and remains under active development.

### Windows

Windows installation uses PowerShell and the project's dependency bootstrap and configuration installer.

**1. Install dependencies**

Run the following in PowerShell 7:

```powershell
$BootstrapUrl = 'https://raw.githubusercontent.com/hetfs/nvim-config/main/bootstrap.ps1'
$BootstrapPath = Join-Path $env:TEMP 'nvim-config-bootstrap.ps1'

Invoke-WebRequest -Uri $BootstrapUrl -OutFile $BootstrapPath
Unblock-File -LiteralPath $BootstrapPath

& $BootstrapPath
```

The bootstrap downloads the Windows dependency scripts and runs the dependency orchestrator. The downloaded scripts are retained in:

```text
%TEMP%\nvim-config-windows
```

Git must be installed separately.

**2. Install the Neovim configuration**

Clone the repository and run its root-level installer:

```powershell
git clone https://github.com/hetfs/nvim-config.git
Set-Location .\nvim-config

.\install.ps1
```

The installer prepares and validates the configuration before activating it under `%LOCALAPPDATA%\nvim`.

For complete instructions, including standalone dependency installers, backup behavior, optional parameters, and verification, see the Windows Installation Guide.

### Linux and macOS

Linux and macOS installation uses the root-level Bash installer.

**1. Install prerequisites**

Ensure Bash, Git, and Neovim 0.12.0 or later are available.

**2. Clone the repository**

```bash
git clone https://github.com/hetfs/nvim-config.git
cd nvim-config
```

**3. Run the installer**

```bash
chmod +x install.sh
./install.sh
```

The installer validates the cloned configuration before changing existing directories. It removes the cloned Git metadata before activating the configuration.

To skip runtime-data backup:

```bash
./install.sh --skip-runtime-data-backup
```

For complete instructions, including installation paths, backup behavior, options, and troubleshooting, see the Linux and macOS Installation Guide.

## Language Support

Stage 13 organizes language-specific configuration into focused packs under `lua/langs/`.

Each pack contributes language metadata through the existing language registry.

The current implementation includes **17 language and tooling integrations**:

- 12 core language groups.
- 5 additional integrations.
- 4 future language candidates tracked separately.

<details>
<summary><strong>Core languages</strong></summary>

The following languages form the core language baseline.

| Language              | Classification |
| --------------------- | -------------- |
| C                     | Core           |
| HTML                  | Core           |
| JavaScript/TypeScript | Core           |
| JSON                  | Core           |
| Lua                   | Core           |
| Markdown              | Core           |
| PowerShell            | Core           |
| Python                | Core           |
| Rust                  | Core           |
| Shell                 | Core           |
| TOML                  | Core           |
| YAML                  | Core           |

</details>

<details>
<summary><strong>Additional integrations</strong></summary>

| Language or format | Classification |
| ------------------ | -------------- |
| C++                | Additional     |
| Docker             | Additional     |
| Go                 | Additional     |
| MDX                | Additional     |
| SQL                | Additional     |

C++ remains separate from the core C language integration. MDX is also tracked separately from Markdown.

</details>

<details>
<summary><strong>Future language support</strong></summary>

The following languages are candidates for future implementation:

- Java
- Kotlin
- Swift
- Zig

These candidates are not implemented integrations and are excluded from the Stage 13 completion count.

Each candidate requires an independent evaluation covering:

- Language-server support.
- Formatting and linting tools.
- Tree-sitter parser availability.
- External dependencies.
- Platform compatibility.
- Architectural fit.
- Validation requirements.

</details>

<details>
<summary><strong>Language pack architecture</strong></summary>

Language packs reuse the existing Neovim configuration architecture. They do not introduce a separate language-server manager or install external tools during Neovim startup.

The implementation follows these principles:

- Use Neovim's native LSP APIs for configuration and activation.
- Keep language-specific settings and tooling metadata within their respective packs.
- Aggregate pack metadata through the existing language registry.
- Keep formatting and diagnostics as separate workflows.
- Manage external tools independently from Neovim plugins.
- Validate actual language-server attachment, diagnostics, formatting, parser behavior, and interactive workflows.

Stage 13 is complete for its defined scope. Future language candidates do not reopen or extend that acceptance.

</details>

### Language documentation

- JSON Support
- jq Support
- Python Support
- TOML Support
- YAML Support

## Architecture and Design Principles

The configuration follows a modular architecture that prioritizes native Neovim capabilities and explicit integration boundaries.

<details>
<summary><strong>Design principles</strong></summary>

- **Native-first:** Prefer Neovim's built-in capabilities before introducing plugins.
- **Native plugin management:** Use Neovim's built-in `vim.pack`, not `lazy.nvim`.
- **Modularity:** Keep configuration modules focused and maintainable.
- **Explicit plugin admission:** Evaluate necessity, dependencies, maintenance, and native alternatives before accepting a plugin.
- **Stage-aware implementation:** Introduce features within their assigned roadmap stages.
- **Reproducibility:** Document requirements, dependencies, and architectural decisions.
- **Testability:** Validate implementations and maintain regression coverage.
- **Replaceability:** Retire or replace plugins when evidence justifies the change.
- **Explicit activation:** Installing a shared plugin repository does not automatically enable every module it provides.
- **Direct loading:** Keep configuration module loading explicit in the root `init.lua`.
- **External dependency separation:** Plugins do not automatically install the executables or language servers they use.
- **Explicit state changes:** Keep session operations deliberate and distinguish project root detection from automatic working-directory changes.
- **Behavior-based verification:** Distinguish successful registration and configuration checks from verified interactive behavior.

</details>

<details>
<summary><strong>Configuration architecture</strong></summary>

The configuration uses focused modules and explicit integration boundaries.

Language-specific configuration lives under `lua/langs/`, while shared functionality remains within the existing configuration modules.

The architecture avoids introducing duplicate frameworks for functionality already provided by Neovim or existing project modules.

</details>

## Core Workflows

<details>
<summary><strong>Native LSP</strong></summary>

The configuration uses Neovim's native:

- `vim.lsp.config()`
- `vim.lsp.enable()`

APIs for language-server configuration and activation.

Shared attachment behavior is maintained separately from language-specific server settings.

`nvim-lspconfig` and `lazydev.nvim` provide supporting integration where required. Language-server executables remain external dependencies.

</details>

<details>
<summary><strong>Completion and snippets</strong></summary>

The completion workflow uses:

| Component            | Responsibility                               |
| -------------------- | -------------------------------------------- |
| `blink.cmp`          | Completion                                   |
| `friendly-snippets`  | Snippet definitions                          |
| `mini.pairs`         | Automatic bracket and quote pairing          |
| Native `vim.snippet` | Snippet expansion and placeholder navigation |

The configuration avoids LuaSnip, nvim-cmp, and Mason.

</details>

<details>
<summary><strong>Formatting</strong></summary>

[Conform.nvim](https://github.com/stevearc/conform.nvim) provides the Neovim-side formatting interface.

Formatting is explicit and manual by default:

- `:Format` formats the current buffer.
- `<leader>cf` invokes the same workflow.
- Formatter metadata is declared by language packs.
- Missing formatter executables produce warnings.
- LSP formatting is explicitly disabled.
- Format-on-save is not configured.

</details>

<details>
<summary><strong>Git, projects, and sessions</strong></summary>

| Component       | Responsibility                                        |
| --------------- | ----------------------------------------------------- |
| Gitsigns        | Git change indicators and hunk workflows              |
| Lazygit         | Optional external terminal application                |
| `mini.sessions` | Explicit session save, restore, and delete operations |
| `project.nvim`  | Project root detection and navigation                 |

Project root detection does not automatically change Neovim's working directory under the current configuration.

Session reads and writes are explicit rather than automatic.

</details>

<details>
<summary><strong>Debugging (DAP)</strong></summary>

The configuration provides a modular debugging environment using Neovim's native plugin management and the Debug Adapter Protocol.

The current implementation includes:

| Component               | Responsibility                              |
| ----------------------- | ------------------------------------------- |
| `nvim-dap`              | Core DAP client and debugging sessions      |
| `nvim-dap-ui`           | Debugging interface                         |
| `nvim-nio`              | Required asynchronous dependency for DAP UI |
| `nvim-dap-virtual-text` | Inline variable and expression information  |
| OSV                     | Debugging Lua code running inside Neovim    |
| `lldb-dap`              | Native C and C++ debugging                  |

Shared DAP initialization and adapter registration are maintained separately from language-specific configurations.

**Current configuration structure:**

```text
lua/
├── config/
│   ├── dap/
│   │   ├── adapters.lua
│   │   └── setup.lua
│   └── keymaps.lua
│
├── langs/
│   ├── lua/
│   │   └── dap.lua
│   └── c_cpp/
│       └── dap.lua
│
└── plugins/
    └── 31-dap.lua
```

All user-facing debugging keymaps remain centralized in `lua/config/keymaps.lua`, using the `<leader>d` namespace.

The shared setup is responsible for:

- DAP initialization.
- Adapter registration.
- Debugging signs and highlights.
- DAP UI configuration.
- Virtual-text configuration.
- Session lifecycle integration.
- Language-specific DAP configuration loading.

Language modules provide their own debugging configurations without duplicating shared adapter registration.

### Implemented debugging workflows

The current implementation supports:

- Lua debugging through OSV.
- C debugging through LLDB.
- C++ debugging through LLDB.
- Breakpoint management.
- Conditional breakpoints.
- Debug session control.
- Stepping through code.
- Debug REPL access.
- Expression evaluation.
- Variable inspection.
- DAP UI lifecycle management.

The C and C++ launch configurations expect an already compiled executable with compatible debug symbols. Compilation remains a separate workflow.

OSV is specifically for Lua code running inside Neovim. It is not a standalone Lua interpreter debugger.

### DAP validation results

All nine reported DAP tests passed:

| Test                            | Result |
| ------------------------------- | ------ |
| DAP modules load successfully   | PASS   |
| LLDB adapter is detected        | PASS   |
| DAP UI opens and closes         | PASS   |
| DAP keymaps are registered      | PASS   |
| Breakpoints work                | PASS   |
| Lua OSV debugging works         | PASS   |
| C debugging works               | PASS   |
| C++ debugging works             | PASS   |
| DAP UI closes after termination | PASS   |

These results establish successful validation of the tested implementation. They do not establish completion of every planned debugger integration or cross-platform support.

See DAP Configuration for the architecture, plugin selection, debugger dependencies, implementation details, keymaps, and validation strategy.

</details>

## Roadmap and Project Status

The project follows a **31-stage roadmap**.

Implementation, validation, and formal stage acceptance are tracked separately. A feature being implemented or loading successfully does not automatically mean its stage is complete.

<details>
<summary><strong>Roadmap overview</strong></summary>

| Stage | Scope                                                          | Status                                                        |
| ----- | -------------------------------------------------------------- | ------------------------------------------------------------- |
| 01–03 | Foundation and modular configuration                           | Complete                                                      |
| 04    | Native Workflows                                               | In progress                                                   |
| 05–09 | Plugin management, discovery, navigation, Tree-sitter, and LSP | Complete                                                      |
| 10    | Completion and Snippets                                        | Implementation complete; interactive verification outstanding |
| 11    | Manual Formatting                                              | Complete                                                      |
| 12    | Git, Root, and Sessions                                        | In progress; closeout outstanding                             |
| 13    | Language Packs                                                 | Complete                                                      |
| 14    | Debugging (DAP)                                                | In progress; core DAP, Lua/OSV, C, and C++ tests passed       |
| 15    | Development Workflows                                          | Configuration complete; formal acceptance pending             |
| 16    | Reserved                                                       | Scope undefined                                               |
| 17–20 | Later roadmap stages                                           | Implemented; behavioral/runtime acceptance outstanding        |
| 21–22 | Later roadmap stages                                           | Complete                                                      |
| 23–26 | Later roadmap stages                                           | Implemented; behavioral/visual acceptance outstanding         |
| 27–28 | Later roadmap stages                                           | Complete                                                      |
| 29–31 | Later roadmap stages                                           | Planned                                                       |

See Roadmap for complete stage definitions, dependencies, implementation progress, and acceptance criteria.

</details>

<details>
<summary><strong>Outstanding work</strong></summary>

### Stage 04 — Native Workflows

Native commenting remains unresolved.

Mapping registration and smoke-test assertions are not sufficient evidence that commenting works correctly in the configured session.

The root cause and interactive behavior must be resolved before the stage can close.

### Stage 10 — Completion and Snippets

Implementation is complete.

Interactive verification remains outstanding for:

- Snippet discovery and expansion.
- Placeholder navigation.
- The complete automatic-pairing workflow.
- Related mapping regressions.

### Stage 12 — Git, Root, and Sessions

Gitsigns, `project.nvim`, and `mini.sessions` are implemented.

Interactive Git workflows, project navigation, and session save/restore have passed validation. Stage 12 smoke tests also pass on Neovim 0.12.6.

Outstanding closeout requirements include:

- Documentation updates.
- Dependency references.
- Keymap references.
- Remaining stage acceptance requirements.
- Investigation of a headless `project.nvim` history-write warning observed during exit.

### Stage 14 — Debugging (DAP)

The core DAP implementation is configured and validated.

The following tests pass:

- DAP modules load successfully.
- LLDB adapter is detected.
- DAP UI opens and closes.
- DAP keymaps are registered.
- Breakpoints work.
- Lua OSV debugging works.
- C debugging works.
- C++ debugging works.
- DAP UI closes after termination.

All nine reported tests passed.

Remaining work concerns the broader Stage 14 scope:

- Implement and validate Rust debugging through LLDB.
- Implement and validate Python debugging through debugpy.
- Implement JavaScript and TypeScript debugging through vscode-js-debug.
- Implement PowerShell debugging through PowerShell Editor Services.
- Implement optional Go debugging through Delve.
- Implement standalone Lua debugging through EmmyLua DAP.
- Implement Bash debugging through Bash Debug.
- Document and validate external debugger dependencies.
- Verify Windows, Linux, and macOS compatibility.
- Complete remaining regression and stage acceptance checks.

The existing DAP implementation should be preserved. Further work should extend the validated architecture rather than replace it.

Stage 14 remains in progress until its full completion criteria are satisfied.

### Stage 15 — Development Workflows

The CodeCompanion configuration work is complete.

Formal acceptance remains pending, including validation of the configured provider and relevant development workflows.

</details>

<details>
<summary><strong>Stage acceptance policy</strong></summary>

Later stages can be implemented and validated independently. Their progress does not satisfy unfinished requirements in earlier stages.

A stage should only be marked complete when its defined requirements and acceptance criteria have been satisfied.

</details>

## Validation

Run validation commands from the repository root.

The examples below use PowerShell, matching the documented Windows setup.

<details>
<summary><strong>Check Lua syntax</strong></summary>

```powershell
nvim --headless -u NONE -l scripts/check-syntax.lua
```

The checker compiles discovered Lua files without executing their contents.

It exits with status `0` when all checked files compile successfully and a nonzero status when syntax errors are found.

</details>

<details>
<summary><strong>Run Lua lint</strong></summary>

LuaCheck is optional. If installed, run the repository-wide check:

```powershell
$LuaFiles = Get-ChildItem -Path . -Recurse -Filter "*.lua" -File |
    Where-Object {
        $_.FullName -notmatch '[\\/](\.git|node_modules|vendor|build|dist)[\\/]'
    } |
    ForEach-Object {
        $_.FullName
    }

luacheck `
    --no-config `
    --std luajit `
    --globals vim Snacks `
    --no-color `
    $LuaFiles
```

This uses the LuaJIT standard because Neovim embeds LuaJIT.

LuaCheck is a standalone repository check, not a Neovim startup dependency or diagnostics integration.

</details>

<details>
<summary><strong>Run the smoke test</strong></summary>

```powershell
nvim --headless -u init.lua -c "luafile scripts/smoke-tests/smoke.lua"
```

The smoke test checks:

- Neovim version.
- Representative options.
- Leader keys.
- Module loading.
- Keymaps.
- Autocommand registration.
- Configuration and workflow assertions implemented in the test suite.

A passing smoke test does not establish that every workflow behaves correctly during interactive use. Test interactive behavior separately before accepting a stage.

**Important:** Use the `-c "luafile scripts/smoke-tests/smoke.lua"` invocation shown above. Do not substitute `-l scripts/smoke.lua` for this smoke-test command. Startup behavior differs and can produce misleading option-check failures.

</details>

<details>
<summary><strong>Verify the colorscheme</strong></summary>

```powershell
nvim --headless -u init.lua `
    -c "lua print('colorscheme:', vim.g.colors_name)" `
    -c "lua print('catppuccin module:', package.loaded['catppuccin'] ~= nil)" `
    -c "qa!"
```

Expected values:

- Active colorscheme: `catppuccin-mocha`
- Loaded Catppuccin module: `true`

</details>

<details>
<summary><strong>Verify Tree-sitter prerequisites</strong></summary>

```powershell
gcc --version
g++ --version
tree-sitter --version
tar --version
$env:CC
```

Then open a supported file in Neovim and inspect a syntax token with:

```vim
:Inspect
```

External dependency checks alone do not prove that a parser is installed or highlighting works.

</details>

<details>
<summary><strong>Verify LSP</strong></summary>

For LuaLS:

```powershell
Get-Command lua-language-server
```

Open a Lua file and verify that LuaLS attaches.

Test:

- Definition navigation.
- Hover.
- Diagnostics.
- Buffer-local mapping behavior.

A registered LSP configuration does not prove that the server started or attached successfully.

</details>

<details>
<summary><strong>Verify data-pack executables</strong></summary>

After running the relevant dependency installers, execute:

```vim
:lua print(vim.fn.executable("yaml-language-server"))
:lua print(vim.fn.executable("vscode-json-language-server"))
:lua print(vim.fn.executable("jq-lsp"))
:lua print(vim.fn.executable("taplo"))
:lua print(vim.fn.executable("prettier"))
:lua print(vim.fn.executable("jq"))
```

Each command should return `1` when the executable is available through Neovim's `PATH`.

A return value of `0` means Neovim cannot find it.

This verifies executable discovery only. Language-server attachment and feature behavior must be tested separately.

</details>

<details>
<summary><strong>Verify DAP dependencies</strong></summary>

The current native C/C++ debugging workflow requires `lldb-dap` to be available through Neovim's executable search path.

Check from PowerShell:

```powershell
Get-Command lldb-dap
lldb-dap --version
```

Inside Neovim, verify executable discovery:

```vim
:lua print(vim.fn.executable("lldb-dap"))
```

Expected result:

```text
1
```

A successful executable check confirms discovery only. It does not establish that a debugging session can launch successfully.

For Lua/OSV debugging, verify that the OSV plugin is installed and that its adapter configuration loads correctly.

For C and C++, compile the target program with debug symbols and without optimization before starting a debugging session.

</details>

<details>
<summary><strong>Check formatting</strong></summary>

Install [StyLua](https://github.com/JohnnyMorganz/StyLua) separately.

Check formatting:

```powershell
stylua --check .
```

Apply formatting:

```powershell
stylua .
```

Inside Neovim, use `:Format` or `<leader>cf` to manually format the current buffer when its language pack declares an available formatter.

</details>

<details>
<summary><strong>Check the Git diff</strong></summary>

Before committing, review the working tree and staged changes:

```powershell
git status --short
git diff --check
git diff --cached --check
git diff --cached --stat
```

`git diff --check` checks unstaged tracked changes.

`git diff --cached --check` checks staged changes.

Neither includes untracked files until they are staged. Review new files and the complete staged diff before committing.

</details>

<details>
<summary><strong>Validation expectations</strong></summary>

Run syntax, smoke, formatting, and diff checks after changes.

Test new interactive workflows in a real Neovim session before marking their corresponding roadmap stages complete.

</details>

## Plugin Policy

A plugin is not accepted merely because it is popular or appears in another Neovim distribution.

Candidates are evaluated against the following criteria:

- Architectural fit.
- Configuration complexity and replaceability.
- Dependencies and external executables.
- Maintenance and compatibility.
- Necessity and availability of native alternatives.

Accepted plugins may be deferred to their assigned roadmap stages.

Plugins may also be retired or replaced when evidence justifies the change.

The project uses Neovim's native `vim.pack` for plugin management.

Plugin installation, module activation, and feature configuration are explicit decisions.

Lazy-loading is deferred to its assigned roadmap stage and must be validated against the minimum supported Neovim version before adoption.

## Documentation

| Document                     | Purpose                                                                                           |
| ---------------------------- | ------------------------------------------------------------------------------------------------- |
| Architecture                 | Configuration architecture and design boundaries                                                  |
| Dependencies                 | External dependency policy and setup                                                              |
| Keymaps                      | Keymap reference                                                                                  |
| Plugin Admission Policy      | Plugin evaluation and acceptance                                                                  |
| Plugin Inventory             | Plugin inventory                                                                                  |
| Roadmap                      | Stage definitions, progress, and acceptance criteria                                              |
| Native Workflow Testing      | Interactive workflow testing and diagnostics                                                      |
| Windows Installation         | Windows dependency provisioning and configuration installation                                    |
| Linux and macOS Installation | Bash installation, backup behavior, and troubleshooting                                           |
| DAP Configuration            | Debug Adapter Protocol architecture, debugger integrations, dependencies, keymaps, and validation |

Additional language-specific documentation is available in the Language Support section.

## Contributing

Contributions should respect the project's architecture, roadmap, plugin admission policy, and testing requirements.

When contributing:

- Keep changes focused.
- Document relevant architectural decisions.
- Follow existing module boundaries.
- Evaluate native alternatives before introducing plugins.
- Run appropriate automated checks.
- Verify interactive behavior before marking a stage complete.
- Preserve the distinction between implementation, configuration loading, and behavioral acceptance.

Do not treat implementation, successful module loading, or mapping registration as proof of behavioral acceptance.

## License

This project is licensed under the MIT License.

Copyright (c) 2025 HETFS LIMITED
