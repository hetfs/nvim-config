# nvim-config

A native-first, modular Neovim configuration built incrementally around Neovim's built-in capabilities.

> Minimum installation. Compose the rest.

`nvim-config` is a modular Neovim configuration focused on minimal installation, explicit plugin evaluation, reproducible setup, and incremental development.

The project prioritizes Neovim's native capabilities and introduces external plugins only when they provide a clear architectural or workflow benefit.

Plugin management uses Neovim's native `vim.pack` API rather than a third-party plugin manager such as `lazy.nvim`.

The configuration is developed through defined implementation stages. Each stage has its own scope, validation requirements, and acceptance criteria. Implementation, technical validation, and formal stage acceptance are tracked separately.

---

## Requirements

### Core requirements

- **Neovim 0.12.0 or later**
- **Git**
- **fd** — file and directory discovery
- **fzf** — required by the independent `fzf-lua` fuzzy-finding workflow
- **ripgrep (`rg`)** — content-search workflows

### Optional tools

- **lazygit** — terminal-based Git interface
- **ast-grep** — structural code search and pattern matching

Additional tools may be required by individual language packs, formatters, linters, language servers, debuggers, and other integrations.

See [External Tools](docs/architecture/external-tools.md) for the external dependency inventory and their roles.

> Plugins do not automatically install their external executables. Install and verify external tools separately, and make sure they are available in Neovim's `PATH`.

---

## Installation

Configuration installation and external dependency provisioning are separate operations.

- **Configuration installation** places the Neovim configuration in the appropriate configuration directory.
- **Dependency provisioning** installs and verifies external executables required by the configuration.

### Windows

Windows installation uses PowerShell 7 and Neovim's standard Windows configuration and runtime-data directories.

See the [Windows Installation Guide](docs/platforms/windows/installation.md) for the complete procedure.

#### 1. Back up existing runtime data

If the existing Neovim runtime-data directory is present, back it up before proceeding.

```powershell
$dataPath = Join-Path $env:LOCALAPPDATA "nvim-data"
$backupPath = Join-Path $env:LOCALAPPDATA "nvim-data.bak"

if (Test-Path $dataPath) {
    if (Test-Path $backupPath) {
        throw "Backup already exists: $backupPath"
    }

    Rename-Item -Path $dataPath -NewName "nvim-data.bak"
}
```

#### 2. Clone the configuration

```powershell
$configPath = Join-Path $env:LOCALAPPDATA "nvim"

if (Test-Path $configPath) {
    throw "Neovim configuration directory already exists: $configPath"
}

git clone https://github.com/USERNAME/nvim-config.git $configPath
```

Replace `USERNAME` with the repository owner's GitHub username.

#### 3. Optionally remove Git metadata

If you do not want to keep the cloned repository's Git metadata:

```powershell
Remove-Item -Recurse -Force (Join-Path $configPath ".git")
```

This is optional. Keep `.git` if you want to pull updates or manage the configuration as a Git repository.

#### 4. Provision external dependencies

Run the Windows dependency entry point from the cloned repository:

```powershell
Set-Location $configPath
.\scripts\windows\win-depend.ps1
```

This provisions and verifies the external dependencies managed by the project's Windows dependency scripts.

Dependency provisioning is separate from configuration installation. It is not automatically performed by launching Neovim.

#### 5. Launch Neovim

```powershell
nvim
```

On the first launch, Neovim loads the configuration and initializes its configured plugins through `vim.pack`.

For additional Windows-specific configuration instructions, see the [Windows Configuration Guide](docs/platforms/windows/configuration.md).

### Linux

See the [Linux Installation Guide](docs/platforms/linux/installation.md) for the complete procedure.

#### 1. Back up the existing configuration

```bash
if [ -d "$HOME/.config/nvim" ]; then
    mv "$HOME/.config/nvim" "$HOME/.config/nvim.bak"
fi
```

Back up existing Neovim data, state, or cache directories separately if you want to preserve them.

#### 2. Clone the configuration

```bash
git clone https://github.com/USERNAME/nvim-config.git "$HOME/.config/nvim"
```

Replace `USERNAME` with the repository owner's GitHub username.

#### 3. Optionally remove Git metadata

```bash
rm -rf "$HOME/.config/nvim/.git"
```

Keep `.git` if you want to manage updates through Git.

#### 4. Install external dependencies

Install the required external tools using your distribution's package manager or the tools' official installation instructions.

See [External Tools](docs/architecture/external-tools.md) for the dependency list.

#### 5. Launch Neovim

```bash
nvim
```

Neovim loads the configuration and initializes its configured plugins.

### macOS

The configuration is designed around Neovim's standard configuration directory and native plugin management.

Install Neovim, Git, and the external tools required by your workflows. Then clone the repository into:

```text
~/.config/nvim
```

```bash
git clone https://github.com/USERNAME/nvim-config.git "$HOME/.config/nvim"
nvim
```

Replace `USERNAME` with the repository owner's GitHub username.

---

## Project structure

The configuration separates shared infrastructure, plugin configuration, and language-specific integrations.

```text
nvim-config/
├── init.lua
├── lua/
│   ├── config/
│   │   ├── dap/
│   │   └── ...
│   ├── langs/
│   └── plugins/
├── scripts/
│   ├── smoke-tests/
│   └── windows/
├── docs/
│   ├── architecture/
│   ├── decisions/
│   ├── languages/
│   ├── maintenance/
│   ├── platforms/
│   └── plugins/
├── .editorconfig
├── .gitattributes
├── .markdownlint-cli2.yaml
├── LICENSE
├── README.md
└── stylua.toml
```

The configuration is organized around a few responsibilities:

- `init.lua` — configuration entry point.
- `lua/config/` — shared configuration infrastructure and behavior.
- `lua/langs/` — language packs and language-specific feature modules.
- `lua/plugins/` — plugin specifications and configuration.
- `scripts/` — validation and platform-specific dependency provisioning.
- `docs/` — architecture, decisions, language support, platform instructions, plugin documentation, and maintenance guidance.

The language registry discovers language packs using the project's established pack structure. Feature modules such as `dap.lua` are not independent language packs and should not be registered as such.

---

## Design principles

### Native-first

Prefer Neovim's built-in APIs and capabilities before introducing external plugins.

Examples include:

- Native LSP configuration and activation APIs.
- Native snippet support through `vim.snippet`.
- Native package management through `vim.pack`.
- Native Lua modules and configuration loading.

### Explicit plugin admission

A plugin is not included simply because it is popular or widely used.

Evaluate each candidate based on:

- Architectural fit.
- Actual workflow benefit.
- Maintenance and compatibility.
- Dependency requirements.
- Configuration complexity.
- Replaceability.
- Available native alternatives.

See [Plugin Admission Policy](docs/plugins/plugin-policy.md).

### Modular configuration

Keep shared infrastructure separate from language-specific behavior and plugin implementation details.

Modules should have clear responsibilities and predictable loading behavior.

### Reproducibility

Keep external dependencies, plugin activation, configuration behavior, and validation requirements explicit.

### Testability

Validate configuration loading, module behavior, and interactive workflows independently.

A successful syntax check does not establish that an interactive feature works correctly.

### Replaceability

Avoid unnecessary coupling between shared configuration and individual plugins. Prefer clear interfaces and native APIs where practical.

### Explicit state changes

Operations that change persistent state, such as session writes and project navigation, should be deliberate rather than hidden side effects.

---

## Language support

Language-specific configuration is organized under `lua/langs/`.

The language-pack architecture separates language metadata and tooling from shared configuration infrastructure.

Language packs contribute metadata through the existing registry. Shared modules use that metadata to configure language tooling without duplicating common behavior.

### Supported language and tooling groups

The project currently organizes its language support into 17 integrations.

**Core language groups**

- C
- HTML
- JavaScript and TypeScript
- JSON
- Lua
- Markdown
- PowerShell
- Python
- Rust
- Shell
- TOML
- YAML

**Additional integrations**

- C++
- Docker
- Go
- MDX
- SQL

**Future candidates**

- Java
- Kotlin
- Swift
- Zig

The future candidates are not part of the current supported integration count.

### Language-pack architecture

The language-pack design follows these principles:

- Language-specific settings and tooling metadata belong in the appropriate pack.
- Shared infrastructure remains outside individual language packs.
- Language discovery uses the existing registry.
- LSP configuration uses Neovim's native APIs.
- Formatting and diagnostics remain separate concerns.
- External executables are managed independently from plugin configuration.
- Language-specific feature modules do not automatically become language-pack registry entries.
- New integrations must be validated for LSP attachment, diagnostics, formatting, parser support, and relevant interactive workflows.

For example, a language pack may expose language metadata while a separate `dap.lua` module provides debugger configuration. The debugger module is a feature module, not another language pack.

### Language documentation

See:

- [Language Support Architecture](docs/architecture/language-support.md)
- [Adding a Language](docs/architecture/adding-a-language.md)
- [Language-specific documentation](docs/languages/)

---

## Core workflows

### Native LSP

The configuration uses Neovim's native LSP APIs:

- `vim.lsp.config()` for server configuration.
- `vim.lsp.enable()` for server activation.

Shared LSP attachment behavior is separated from individual server configuration.

The configuration uses supporting integrations such as `nvim-lspconfig` and `lazydev.nvim` where appropriate. Language-server executables remain external dependencies and must be installed separately.

See [LSP Architecture](docs/architecture/lsp.md) and [LSP Configuration Decisions](docs/decisions/lsp-configuration.md).

### Completion and snippets

The completion workflow uses:

- `blink.cmp`
- `friendly-snippets`
- `mini.pairs`
- Neovim's native `vim.snippet` API

The configuration does not use LuaSnip, `nvim-cmp`, or Mason.

Snippet expansion and navigation use Neovim's native snippet functionality, while completion and snippet sources are integrated through the configured completion workflow.

See [Blink Completion Configuration](docs/plugins/completion/blink-cmp-completion.md) and [Completion Testing](docs/plugins/completion/completion-testing.md).

### Formatting

Formatting is managed through Conform.nvim.

The workflow provides:

- Manual formatting through `:Format`.
- A `<leader>cf` formatting mapping.
- Formatter metadata declared by language packs.
- Warnings when configured formatter executables are unavailable.
- Explicit separation between formatting and LSP diagnostics.

LSP formatting is disabled in favor of the configured formatter workflow.

Format-on-save is not enabled.

Formatter executables must be installed separately and available in Neovim's `PATH`.

### Git, projects, and sessions

The configuration integrates:

- Gitsigns for Git change indicators and related buffer workflows.
- LazyGit as an optional terminal-based Git interface.
- `project.nvim` for project-root detection.
- `mini.sessions` for session management.

Project-root detection does not automatically change Neovim's working directory.

Session reads and writes are explicit operations rather than automatic background state changes.

The implementation and behavioral acceptance of this workflow are tracked separately in the roadmap.

See [Git Integration](docs/architecture/git-integration.md), [Keymaps](docs/architecture/keymaps.md), and [Git Recovery](docs/maintenance/git-recovery.md).

### Debugging

The debugging workflow uses:

- `nvim-dap`
- `nvim-dap-ui`
- `nvim-nio`
- `nvim-dap-virtual-text`
- `osv`
- `lldb-dap`

Shared DAP initialization and adapter definitions are separated from language-specific debugger configuration.

The current implementation includes:

```text
lua/
├── config/
│   ├── dap/
│   │   ├── adapters.lua
│   │   └── setup.lua
│   └── keymaps.lua
├── langs/
│   ├── lua/
│   │   └── dap.lua
│   └── c_cpp/
│       └── dap.lua
└── plugins/
    └── dap.lua
```

The debugger mappings use the `<leader>d` namespace.

#### Implemented functionality

The current implementation includes:

- Lua debugging through OSV.
- C and C++ debugging through LLDB.
- Breakpoint management.
- Conditional breakpoints.
- Debug-session control.
- Stepping controls.
- DAP REPL access.
- Expression evaluation.
- Variable inspection.
- Debug UI lifecycle management.

C and C++ debugging requires a compiled executable with debug symbols. Compilation is a separate workflow and is not performed automatically by the debugger configuration.

OSV is intended for debugging Lua code running inside Neovim. It is not a general-purpose debugger for standalone Lua interpreter processes.

#### Current validation

The following core areas have been tested:

1. DAP modules load successfully.
2. LLDB adapter availability is detected.
3. DAP UI configuration loads.
4. Debugger keymaps are registered.
5. Breakpoint operations work.
6. Lua OSV integration works.
7. C debugging works.
8. C++ debugging works.
9. Debug UI closes correctly.

These checks validate the current core implementation. They do not mean the entire debugging roadmap stage has been formally accepted.

#### Remaining planned integrations

Stage 14 remains in progress. Planned work includes:

- Rust debugging through LLDB.
- Python debugging through debugpy.
- JavaScript and TypeScript debugging through vscode-js-debug.
- PowerShell debugging through PowerShell Editor Services.
- Optional Go debugging through Delve.
- Standalone Lua debugging through an EmmyLua-compatible DAP adapter.
- Bash debugging.
- External debugger dependency provisioning.
- Cross-platform compatibility.
- Regression testing and formal stage acceptance.

See [DAP Configuration](docs/plugins/debugging/dap-configuration.md).

---

## Plugin management

The configuration uses Neovim's native `vim.pack` API.

Third-party plugin managers such as `lazy.nvim` are not used.

Plugin installation, module activation, and feature configuration are treated as distinct concerns.

Plugin loading and lazy-loading behavior should be introduced deliberately and validated against the project's minimum supported Neovim version.

### Plugin admission

A candidate plugin is evaluated based on:

- Whether a native Neovim capability already provides the required behavior.
- Whether the plugin solves a concrete workflow problem.
- Its maintenance and compatibility status.
- Its dependency requirements.
- Its architectural complexity.
- Whether its functionality can be replaced or removed cleanly.

Plugins may be deferred to a later roadmap stage or rejected when they do not provide sufficient value.

See:

- [Plugin Admission Policy](docs/plugins/plugin-policy.md)
- [Plugin Inventory](docs/plugins/plugin-inventory.md)

---

## Roadmap and implementation status

The project follows a 31-stage roadmap.

A stage can be implemented without being fully validated or formally accepted. The roadmap therefore distinguishes between implementation progress, technical validation, and acceptance.

See the [Project Roadmap](docs/architecture/roadmap.md) for the detailed scope and acceptance criteria.

### Current stage overview

| Stage | Area | Status |
|---|---|---|
| 01–03 | Foundation and modular configuration | Complete |
| 04 | Native Workflows | In progress |
| 05–09 | Plugin management, discovery, navigation, Tree-sitter, and LSP | Complete |
| 10 | Completion and Snippets | Implementation complete; interactive verification outstanding |
| 11 | Manual Formatting | Complete |
| 12 | Git, Root, and Sessions | In progress; closeout outstanding |
| 13 | Language Packs | Complete |
| 14 | Debugging | In progress |
| 15 | Development Workflows | Configuration complete; formal acceptance pending |
| 16 | Reserved | Scope undefined |
| 17–20 | Additional workflows | Implemented; behavioral/runtime acceptance outstanding |
| 21–22 | Additional workflows | Complete |
| 23–26 | Additional workflows | Implemented; behavioral/visual acceptance outstanding |
| 27–28 | Additional workflows | Complete |
| 29–31 | Future work | Planned |

The detailed roadmap is authoritative for individual stage scope and acceptance criteria.

### Outstanding work

#### Stage 04 — Native Workflows

Native commenting remains unresolved.

Registration and smoke-test assertions are not sufficient to establish correct behavior. The root cause must be identified and the workflow validated interactively before acceptance.

#### Stage 10 — Completion and Snippets

Interactive verification remains outstanding for:

- Snippet discovery and expansion.
- Placeholder navigation.
- Automatic pairing.
- Completion and mapping regressions.

#### Stage 12 — Git, Root, and Sessions

The Gitsigns, `project.nvim`, and `mini.sessions` configuration is implemented.

The current validation includes:

- Interactive Git workflows.
- Project navigation.
- Session save and restore.
- Passing smoke tests on Neovim 0.12.6.

Remaining closeout work includes documentation, dependency and keymap references, and the outstanding acceptance checks.

A `project.nvim` headless history-write warning also remains to be investigated.

#### Stage 14 — Debugging

The core DAP implementation, Lua OSV integration, and C/C++ debugging have passed the current tests.

The additional language integrations, external debugger provisioning, cross-platform checks, and formal acceptance remain outstanding.

#### Stage 15 — Development Workflows

CodeCompanion configuration work is complete.

Formal acceptance remains pending, including provider configuration and validation of the relevant workflows.

### Stage acceptance policy

Later stages may be implemented and validated independently of earlier unfinished stages.

However, an earlier stage must not be marked complete until all of its defined requirements and acceptance criteria have been met.

A successful module load, registration check, or smoke test is not a substitute for validating the actual user-facing behavior.

---

## Validation

Validation should cover syntax, configuration loading, smoke tests, external dependencies, and interactive behavior.

Run commands from the project root unless otherwise specified.

### Lua syntax

```powershell
nvim --headless -u NONE -l scripts/check-syntax.lua
```

### Configuration smoke tests

```powershell
nvim --headless -u init.lua -c "luafile scripts/smoke-tests/smoke.lua"
```

### Colorscheme and plugin loading

```powershell
nvim --headless -u init.lua `
    -c "lua print('colorscheme:', vim.g.colors_name)" `
    -c "lua print('catppuccin module:', package.loaded['catppuccin'] ~= nil)" `
    -c "qa!"
```

Expected output:

```text
colorscheme: catppuccin-mocha
catppuccin module: true
```

### Tree-sitter prerequisites

Verify the compiler and related tools:

```powershell
gcc --version
g++ --version
tree-sitter --version
tar --version
$env:CC
```

Open a supported file and use:

```vim
:Inspect
```

This helps verify that the expected parser and highlighting queries are available.

### Data-language-pack executables

Check the availability of the configured data-language tools:

```vim
:lua print(vim.fn.executable("yaml-language-server"))
:lua print(vim.fn.executable("vscode-json-language-server"))
:lua print(vim.fn.executable("jq-lsp"))
:lua print(vim.fn.executable("taplo"))
:lua print(vim.fn.executable("prettier"))
:lua print(vim.fn.executable("jq"))
```

Expected result for an installed executable:

```text
1
```

A result of `0` means the executable is not available through Neovim's `PATH`.

Executable discovery alone does not prove that a language server attaches correctly or that a formatter or other feature works. Verify the actual workflow.

### DAP dependencies

On Windows, check LLDB availability:

```powershell
Get-Command lldb-dap
lldb-dap --version
```

From Bash:

```bash
command -v lldb-dap
lldb-dap --version
```

From Neovim:

```vim
:lua print(vim.fn.executable("lldb-dap"))
```

A result of `1` indicates that Neovim can find the executable.

For C and C++ debugging, compile the target with debug symbols and without optimization before testing the debugger workflow.

### Formatting

Check StyLua availability:

```powershell
stylua --version
```

Check formatting without modifying files:

```powershell
stylua --check .
```

Apply formatting when necessary:

```powershell
stylua .
```

Inside Neovim, test the configured formatter using:

```vim
:Format
```

or the `<leader>cf` mapping.

### Git checks

Inspect the working tree:

```powershell
git status --short
```

Check unstaged changes:

```powershell
git diff --check
```

Check staged changes:

```powershell
git diff --cached --check
```

Review the staged change summary:

```powershell
git diff --cached --stat
```

Remember:

- `git diff` checks unstaged changes.
- `git diff --cached` checks staged changes.
- Untracked files are not included in either diff until staged.

### Validation expectations

Before marking a stage complete:

1. Run the relevant syntax checks.
2. Run configuration and module smoke tests.
3. Verify required external executables.
4. Test the actual interactive workflow.
5. Check for regressions in related mappings and features.
6. Update the relevant documentation.
7. Confirm that the stage's acceptance criteria have been met.

---

## Documentation

Project documentation is organized by responsibility.

### Architecture

| Document | Description |
|---|---|
| [Architecture](docs/architecture/architecture.md) | Overall configuration architecture and module boundaries |
| [Adding a Language](docs/architecture/adding-a-language.md) | Process for introducing a language integration |
| [External Tools](docs/architecture/external-tools.md) | External executables and dependency responsibilities |
| [Git Integration](docs/architecture/git-integration.md) | Git-related configuration and workflows |
| [Keymaps](docs/architecture/keymaps.md) | Shared and language-specific keybindings |
| [Language Support](docs/architecture/language-support.md) | Language-pack architecture and supported integrations |
| [LSP](docs/architecture/lsp.md) | Native LSP architecture and workflow |
| [Restart](docs/architecture/restart.md) | Configuration restart and reload behavior |
| [Roadmap](docs/architecture/roadmap.md) | Project stages, implementation progress, and acceptance criteria |

### Decisions

| Document | Description |
|---|---|
| [Language Packs](docs/decisions/language-packs.md) | Language-pack design decisions |
| [LSP Configuration](docs/decisions/lsp-configuration.md) | LSP configuration decisions and rationale |

### Languages

Language-specific documentation is maintained under [`docs/languages/`](docs/languages/).

It includes documentation for C, C++, Docker, Go, JavaScript, Lua, Markdown, PowerShell, Python, Rust, Shell, web technologies, and data-language integrations.

### Platforms

| Document | Description |
|---|---|
| [Linux Installation](docs/platforms/linux/installation.md) | Linux configuration installation |
| [Windows Installation](docs/platforms/windows/installation.md) | Windows installation and dependency provisioning |
| [Windows Configuration](docs/platforms/windows/configuration.md) | Windows-specific configuration instructions |
| [Rust Installation on Windows](docs/platforms/windows/rust-installation.md) | Rust toolchain installation on Windows |

### Plugins

| Document | Description |
|---|---|
| [AI Integration](docs/plugins/ai-integration.md) | AI-related plugin integration |
| [Plugin Inventory](docs/plugins/plugin-inventory.md) | Current plugin inventory |
| [Plugin Policy](docs/plugins/plugin-policy.md) | Plugin evaluation and admission policy |
| [Blink Completion](docs/plugins/completion/blink-cmp-completion.md) | Completion configuration |
| [Completion Testing](docs/plugins/completion/completion-testing.md) | Completion and snippet validation |
| [DAP Configuration](docs/plugins/debugging/dap-configuration.md) | Debug Adapter Protocol configuration |
| [Tree-sitter Configuration](docs/plugins/syntax/treesitter-configuration.md) | Tree-sitter parser and syntax configuration |
| [Neotest Configuration](docs/plugins/testing/neotest-configuration.md) | Neotest integration |

### Maintenance

| Document | Description |
|---|---|
| [Git Recovery](docs/maintenance/git-recovery.md) | Git recovery and repository maintenance procedures |

---

## Contributing

Contributions should respect the project's architecture, roadmap, plugin admission policy, and testing requirements.

When contributing:

- Keep changes focused.
- Document relevant architectural decisions.
- Follow existing module boundaries.
- Evaluate native alternatives before introducing plugins.
- Keep language-specific behavior inside the appropriate language modules.
- Keep feature modules separate from language-pack registration.
- Keep external dependency provisioning separate from plugin configuration.
- Run appropriate automated checks.
- Verify interactive behavior before marking a stage complete.
- Preserve the distinction between implementation, configuration loading, and behavioral acceptance.

See [Contributing](Contributing.md) for contribution guidance.

---

## License

See [LICENSE](LICENSE).


