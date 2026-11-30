# Language Support

## Purpose

This document is the central index of language support in `nvim-config`.

It defines the supported language inventory, distinguishes core language support from additional integrations, records the tooling architecture, and links language-specific implementation details to their dedicated documentation.

The goal is to provide practical language support without turning the configuration into a large, tightly coupled plugin collection.

> **Minimum installation. Compose the rest.**

## 1. Support Model

Language support is organized into two groups:

1. **Core language support** — the primary language groups maintained by the project.
2. **Additional integrations** — supplementary language ecosystems and specialized integrations maintained alongside the core baseline.

Language support is implemented through project-owned language packs under:

`lua/langs/`

The language registry discovers root-level language-pack modules, excludes its own `init.lua` module, and initializes the discovered packs in a deterministic order.

The current registry initializes discovered packs automatically. It does not implement a separate user-controlled optional-pack activation mechanism.

Additional integrations must therefore follow the existing registry contract. Their presence in the inventory does not imply that their plugins or external dependencies are installed, available, or fully validated.

### Language packs, plugins, and external tools

A language pack is not a plugin or an external executable.

A pack declares language-specific configuration and may depend on:

- Language servers.
- Formatters.
- Linters.
- Tree-sitter parsers.
- Debug adapters.
- Language runtimes and compilers.
- Existing Neovim plugins.

These dependencies are managed independently and must be justified by the capabilities they provide.

Plugin provisioning does not install external executables, and a configured executable does not prove that its integration works.

## 2. Design Principles

The language-support architecture follows these principles:

- Prefer Neovim's built-in capabilities before introducing additional plugins.
- Use the existing native `vim.pack` plugin-management workflow.
- Do not introduce Mason as the default external-tool installer.
- Keep language-specific configuration inside focused language-pack modules.
- Keep shared infrastructure outside individual language packs.
- Separate plugin installation from external executable installation.
- Use Neovim's native LSP configuration and activation APIs.
- Keep formatter selection explicit and deterministic.
- Keep linting separate from formatting.
- Keep Tree-sitter configuration centralized.
- Avoid duplicate ownership of filetypes and shared behavior.
- Validate language-specific functionality independently.
- Preserve visible errors for invalid configuration and missing required definitions.
- Report missing executables accurately.
- Do not enable format-on-save by default.
- Do not enable LSP formatting fallback by default.

A language pack must have a clear responsibility, a documented dependency contract, representative fixtures, and repeatable validation.

## 3. Language Categories

The inventory uses eight categories to organize language support consistently.

| Category | Scope |
|---|---|
| General-purpose programming | Application development, scripting, and general software engineering |
| Systems programming | Low-level development, systems software, and performance-sensitive applications |
| Shell and automation | Shell languages and automation scripting |
| Web development | Browser-facing languages, markup, stylesheets, and web applications |
| Data and configuration | Structured data, configuration formats, and data-processing languages |
| Markup and documentation | Documentation formats and technical publishing |
| Query languages | Database and query-oriented languages |
| Infrastructure and build tools | Container definitions, build systems, and infrastructure configuration |

Categories describe a language's primary role. They do not determine whether its support is core or additional.

## 4. Core Language Inventory

The core inventory contains thirteen language groups.

| Language group | Category | Language-pack area |
|---|---|---|
| C | Systems programming | `lua/langs/c/` |
| CSS | Web development | `lua/langs/` |
| HTML | Web development | `lua/langs/` |
| JavaScript and TypeScript | Web development | `lua/langs/` |
| JSON and related data formats | Data and configuration | `lua/langs/data.lua` |
| Lua | General-purpose programming | `lua/langs/lua.lua` |
| Markdown | Markup and documentation | `lua/langs/` |
| PowerShell | Shell and automation | `lua/langs/powershell.lua` |
| Python | General-purpose programming | `lua/langs/python.lua` |
| Rust | Systems programming | `lua/langs/rust.lua` |
| Shell | Shell and automation | `lua/langs/shell.lua` |
| TOML and other data formats | Data and configuration | `lua/langs/data.lua` |
| YAML | Data and configuration | `lua/langs/data.lua` |

The exact module layout must follow the current repository implementation. Nested directories provide language-specific extensions where required.

### 4.1 Lua

**Language pack:** `lua/langs/lua.lua`

Lua support establishes the baseline for the language-pack architecture.

| Capability | Selection |
|---|---|
| Language server | LuaLS (`lua_ls`) |
| Formatter | StyLua |
| Linter | LuaCheck as a standalone CLI tool |
| Tree-sitter parser | `lua` |
| LSP configuration | Neovim native LSP API |
| Development enhancement | lazydev.nvim |

LuaLS is configured through Neovim's native LSP API. Maintained server definitions may be supplied by `nvim-lspconfig`, while Neovim owns configuration and activation.

LuaLS must be installed separately and available on `PATH`.

LuaCheck is not automatically part of the editor's LSP or diagnostics workflow. Its use remains separate from LuaLS diagnostics.

Lazydev provides Lua development context for Neovim APIs and installed plugin libraries. It does not install or activate LuaLS.

**Documentation:** See `docs/languages/lua/support.md` and the relevant external-tool documentation.

### 4.2 Python

**Language pack:** `lua/langs/python.lua`

Python support covers the project's defined Python development workflow.

| Capability | Selection |
|---|---|
| Project and tool workflow | `uv` |
| Language server | Astral Ty |
| Language-server diagnostics | Ty |
| Linter | Ruff CLI (`ruff check`) |
| Additional diagnostics | Ruff diagnostic publication and clearing |
| Formatter | Ruff (`ruff format`) through Conform |
| Tree-sitter parser | `python` |
| Completion | Existing completion integration |

The documented Python validation scope includes:

- The `uv` project workflow.
- Ty language-server functionality and diagnostics.
- Ruff CLI linting through `ruff check`.
- Ruff diagnostic publication and clearing.
- Ty and Ruff coexistence without conflicting diagnostic behavior.
- Language-server attachment after a fresh Neovim start.
- Ruff formatting through the shared Conform integration.
- Automatic completion.
- Tree-sitter syntax highlighting.

Formatting and LSP diagnostics remain separate responsibilities. Ruff formatting runs through Conform; it is not part of the LSP diagnostic workflow.

Python-specific smoke tests are intentionally skipped. Their omission must not be represented as successful automated validation.

Manual completion shortcut configuration belongs to the completion stage and is not part of the Python language-pack implementation.

**Documentation:** See `docs/languages/python/support.md`.

### 4.3 YAML

**Language pack:** `lua/langs/data.lua`

YAML is part of the shared data-language pack rather than a separate `yaml.lua` pack.

| Capability | Selection |
|---|---|
| Language server | YAML Language Server (`yamlls`) |
| Formatter | Prettier |
| Tree-sitter parser | `yaml` |

The pack accounts for supported YAML-related filetypes, including Docker Compose configurations where configured.

Schema configuration, diagnostics, formatting, and parser behavior belong to the data-pack implementation.

### 4.4 JSON and related data formats

**Language pack:** `lua/langs/data.lua`

The shared data pack owns JSON, JSONC, JSON5, jq, TOML, and YAML support.

#### JSON formats

| Format | Language server | Formatter | Parser |
|---|---|---|---|
| JSON | JSON Language Server (`jsonls`) | Prettier | `json` |
| JSONC | JSON Language Server (`jsonls`) | Prettier | `json` |
| JSON5 | Not configured | Prettier | `json5` |

JSON and JSONC use the JSON Language Server.

JSON5 uses Tree-sitter and Prettier without JSON Language Server attachment.

#### jq

| Capability | Selection |
|---|---|
| Language server | jq language server (`jq-lsp`) |
| Execution | Native `vim.system()` integration |
| Tree-sitter parser | `jq` |

jq execution uses Neovim's native process interface rather than introducing a separate execution framework.

#### TOML

| Capability | Selection |
|---|---|
| Language server | Taplo |
| Formatter | Taplo |
| Tree-sitter parser | `toml` |

Parser configuration and parser availability are separate validation concerns. The configured parser must be available and usable in the running Neovim installation.

#### Data-pack scope

The shared data pack covers:

- YAML.
- JSON.
- JSONC.
- JSON5.
- jq.
- TOML.

It must preserve clear filetype ownership, formatter selection, server attachment rules, parser configuration, and dependency reporting for each supported format.

**Documentation:** See `docs/languages/data/data-language-pack.md` and its format-specific references.

### 4.5 Shell

**Language pack:** `lua/langs/shell.lua`

| Capability | Selection |
|---|---|
| Language server | Bash Language Server (`bashls`) |
| Formatter | `shfmt` |
| Tree-sitter parser | `bash` |

The shell pack covers shell scripting, including Bash.

Validation must cover filetype detection, server attachment, formatter execution, and representative shell scripts.

General terminal integration and command-line tooling remain separate from language support.

**Documentation:** See `docs/languages/shell/support.md`.

### 4.6 PowerShell

**Language pack:** `lua/langs/powershell.lua`

| Capability | Selection |
|---|---|
| Language server | PowerShell Editor Services (`powershell_es`) |
| Formatter | PSES formatter through the LSP |
| Linter and diagnostics | PSScriptAnalyzer through PSES |
| Tree-sitter parser | `powershell` |

PowerShell is a core language pack and must be validated on the target Windows environment.

PSES provides formatting through its formatter functionality. This differs from packs that use a standalone formatter executable.

The implementation must not claim that a separate CLI formatter exists when formatting is provided through PSES.

**Documentation:** See `docs/languages/powershell/support.md`.

### 4.7 HTML

HTML belongs to the core web-development support.

| Capability | Selection |
|---|---|
| Language server | HTML language server |
| Formatter | Prettier |
| Tree-sitter parser | `html` |

Emmet is a separate capability. It must not be enabled automatically merely because HTML support is present.

Validation must cover HTML filetype detection, language-server behavior, formatting, and parser functionality.

### 4.8 CSS

CSS belongs to the core web-development support.

| Capability | Selection |
|---|---|
| Language server | CSS language server |
| Formatter | Prettier |
| Tree-sitter parser | `css` |

CSS support must be independently validated. Sharing Prettier with HTML or JavaScript does not remove the need for CSS-specific checks.

### 4.9 JavaScript and TypeScript

JavaScript and TypeScript belong to the core web-development support.

| Capability | Selection |
|---|---|
| Language server | TypeScript Language Server (`ts_ls`) |
| Formatter | Prettier |
| Tree-sitter parsers | `javascript`, `typescript`, `tsx` |

The relevant filetypes include:

- `javascript`
- `javascriptreact`
- `typescript`
- `typescriptreact`

The implementation must preserve clear filetype ownership and avoid duplicate registration by other packs.

Lint-tool selection remains separate. Prettier formatting is not evidence that linting has been configured.

### 4.10 Markdown

Markdown belongs to the core documentation and technical-publishing support.

| Capability | Selection |
|---|---|
| Language server | Marksman |
| Formatter | Prettier |
| Tree-sitter parsers | `markdown`, `markdown_inline` |
| Linter | Separate integration |
| Renderer | Separate integration |

Markdown language support must remain independent of Markdown linting and rendering.

The core Markdown pack must validate:

- Markdown filetype detection.
- Marksman attachment and diagnostics.
- Prettier formatting.
- Both required Tree-sitter parsers.
- Representative Markdown fixtures.
- The manual formatting workflow.

`markdownlint-cli2` remains a separate linting integration.

Markdown rendering also requires an independent compatibility evaluation. Neither linting nor rendering should become an implicit dependency of the core Markdown pack.

**Documentation:** See `docs/languages/markdown/support.md`, `docs/languages/markdown/linting.md`, and `docs/languages/markdown/mdx.md`.

### 4.11 Rust

**Language pack:** `lua/langs/rust.lua`

| Capability | Selection |
|---|---|
| Language server | Rust Analyzer (`rust_analyzer`) |
| Formatter | `rustfmt` |
| Tree-sitter parser | `rust` |

Rust support must validate the Rust toolchain, server attachment, formatter behavior, parser availability, and representative Rust projects.

The language pack must use the shared LSP and formatting infrastructure rather than introducing a separate management workflow.

**Documentation:** See `docs/languages/rust/support.md` and `docs/platforms/windows/rust-installation.md`.

### 4.12 C

C support belongs to the core systems-programming baseline.

Its language-specific implementation and debugging extensions are maintained under:

`lua/langs/c/`

C support must follow the shared LSP, formatting, Tree-sitter, and DAP boundaries.

Compiler, language-server, and debugger executables remain external dependencies.

**Documentation:** See `docs/languages/c/support.md`.

### 4.13 CSS, HTML, and Web Support Boundaries

HTML, CSS, JavaScript, and TypeScript share some tooling, but they retain distinct language responsibilities.

Shared formatter installations do not justify merging their filetype ownership or validation requirements.

Each language must have explicit server, formatter, parser, and filetype declarations where applicable.

Additional web integrations must not silently override the core language packs.

## 5. Additional Language Integrations

The project also maintains five additional language integrations beyond the core inventory.

| Integration | Category | Language-pack area |
|---|---|---|
| C++ | Systems programming | `lua/langs/cpp/` |
| Docker | Infrastructure and build tools | `lua/langs/docker.lua` or its established pack structure |
| Go | General-purpose programming | `lua/langs/go.lua` |
| MDX | Markup and documentation | `lua/langs/markdown/` |
| SQL | Query languages | `lua/langs/sql/` |

These integrations extend the language-support baseline without changing the thirteen core groups.

Their implementation and validation requirements remain specific to each integration.

### C++

C++ support extends the systems-programming configuration.

Its language-specific configuration and debugging extensions belong under:

`lua/langs/cpp/`

C++ must use the shared LSP and DAP architecture rather than duplicating common initialization.

Compiler, language-server, and debugger requirements must be documented separately.

**Documentation:** See `docs/languages/cpp/support.md`.

### Docker

Docker support covers Dockerfiles and related container configuration.

Its implementation must establish filetype ownership and validate the selected language-server, formatter, and parser integrations.

Docker support does not imply that Docker Engine or other container tools are installed.

**Documentation:** See `docs/languages/docker/support.md`.

### Go

Go support covers the Go development workflow.

Its implementation must document the required Go runtime and toolchain, language-server configuration, formatting, parser availability, and representative project validation.

**Documentation:** See `docs/languages/go/support.md`.

### MDX

MDX support extends the Markdown-related configuration.

It must preserve the distinction between Markdown, MDX, and JavaScript/TypeScript filetypes.

MDX support must not duplicate shared Markdown infrastructure or claim that Markdown rendering and linting are automatically configured.

**Documentation:** See `docs/languages/markdown/mdx.md`.

### SQL

SQL support covers query-oriented language editing.

Its language-specific configuration belongs under:

`lua/langs/sql/`

The selected language server, formatter, parser, and external dependencies must be documented according to the implemented configuration.

Database connectivity and execution are separate capabilities. SQL language support does not imply that a database client or database server is installed.

**Documentation:** See `docs/languages/data/sql.md`.

## 6. Shared Language-Pack Architecture

Language-specific configuration must remain modular while shared behavior stays centralized.

| Component | Responsibility |
|---|---|
| `lua/langs/init.lua` | Discover and initialize project-owned language packs; coordinate metadata collection |
| `lua/langs/*.lua` | Define root-level language packs |
| `lua/langs/<language>/` | Hold nested language-specific extensions |
| `lua/config/languages.lua` | Shared language-related configuration where implemented |
| `lua/config/format.lua` | Shared formatting workflow |
| `lua/config/lsp.lua` | Shared native LSP attachment behavior |
| `lua/plugins/treesitter.lua` | Centralized Tree-sitter configuration |
| `scripts/check-syntax.lua` | Lua syntax validation |
| `scripts/smoke.lua` | Configuration and regression smoke checks |

The language registry discovers root-level pack modules under the project-owned `lua/langs/` directory. It excludes `init.lua` and processes discovered packs deterministically.

Nested directories hold language-specific extensions. They are not independent root-level packs unless explicitly loaded by their owning language module.

### Registry responsibilities

The registry is responsible for:

- Discovering project-owned root-level language packs.
- Loading discovered modules.
- Checking the language-pack contract.
- Invoking each pack's `setup()` function.
- Coordinating declared language metadata.
- Supporting metadata collection for shared infrastructure.
- Handling invalid declarations and duplicate ownership clearly.
- Avoiding repeated setup effects when initialization is invoked more than once.

Discovery must not treat arbitrary `langs/` modules elsewhere on Neovim's runtime path as project-owned packs.

### Language-pack contract

A language pack should expose a predictable setup interface and declare only the language-specific configuration it owns.

Language packs should not independently reimplement:

- Shared LSP attachment behavior.
- Common LSP keymaps.
- Shared formatting infrastructure.
- Centralized Tree-sitter setup.
- Shared DAP initialization.
- External dependency installation.

The registry and shared configuration modules coordinate those responsibilities.

Metadata fields and accepted data shapes must remain consistent with the actual registry implementation and its consumers. Documentation must not introduce unsupported metadata fields or imply that an illustrative field is part of the public contract.

## 7. Formatting Contract

Language packs use the shared formatting architecture and Conform integration.

The default workflow is manual:

```vim
:Format
```

The associated keymap is:

```text
<leader>cf
```

The formatting contract is:

- Format-on-save is disabled by default.
- LSP formatting fallback is disabled by default.
- Formatter selection is deterministic.
- User preferences are resolved ahead of pack defaults where supported.
- Duplicate formatter entries are removed.
- Exclusive formatter preferences must not fall back to pack defaults.
- Missing formatters must be reported clearly.
- Formatting must not silently report success when no formatter runs.

Language packs declare formatter metadata. They must not independently configure a second formatting framework.

## 8. LSP Contract

Language servers use Neovim's native LSP configuration and activation APIs.

The project does not use a separate language-server manager.

The shared LSP configuration owns common behavior, while language packs provide language-specific server declarations and project-specific overrides.

Requirements:

- Use valid server identifiers.
- Verify server definitions and executable requirements.
- Keep shared LSP keymaps centralized.
- Avoid duplicate server ownership.
- Validate server attachment using representative fixtures.
- Report unavailable executables accurately.
- Keep project-root behavior consistent with the existing root-management architecture.
- Prefer maintained server defaults over unnecessary project-specific duplication.

`nvim-lspconfig` supplies maintained server definitions. Neovim's native `vim.lsp.config()` and `vim.lsp.enable()` APIs configure and activate servers.

A configured server is not proof that its executable is installed, that it starts successfully, or that it attaches to a buffer.

## 9. Tree-sitter Contract

Tree-sitter configuration remains centralized in:

`lua/plugins/treesitter.lua`

Language packs must not independently initialize or reconfigure the shared Tree-sitter plugin.

For every supported language, verify:

- The parser is included in the configured parser set.
- The parser can be installed or is already available.
- Neovim can create a syntax tree for a representative fixture.
- Highlighting works where enabled.
- Parser names match the actual Tree-sitter configuration.

Parser configuration, parser availability, syntax-tree parsing, and highlighting are separate validation results.

A parser name appearing in a configuration file is not proof that the parser works.

## 10. Linting and Rendering Integrations

Some tools require separate integration decisions and must not be bundled into core language support without evaluation.

### Markdown linting

`markdownlint-cli2` is a separate Markdown linting integration.

Its configuration and documentation must establish:

- Executable and runtime requirements.
- Rule policy and configuration ownership.
- Direct CLI or Neovim integration.
- Whether `nvim-lint` is required.
- Useful diagnostics on valid and invalid fixtures.
- Dependency documentation.

Markdown formatting and linting remain separate responsibilities.

**Documentation:** See `docs/languages/markdown/linting.md`.

### Markdown rendering

`md-render.nvim` is a rendering integration, not an automatic dependency of the Markdown language pack.

Its compatibility evaluation must cover the documented target environment and actual terminal rendering behavior.

The initial compatibility target is:

- Windows.
- Neovim 0.12.6.
- WezTerm.

The evaluation should cover:

- Normal Markdown content.
- Tables.
- Code blocks.
- Local images.
- Remote images.
- Scrolling.
- Resizing.
- Preview cleanup.
- Preservation of the source buffer.

Image rendering must be tested in the actual target terminal. A text-only preview does not satisfy a requirement for inline image rendering.

The renderer must not become a core Markdown dependency until the compatibility evaluation passes.

## 11. External Dependencies

External executables and language runtimes are managed independently of Neovim plugin installation.

The central external-tool reference is:

`docs/architecture/external-tools.md`

For every language, document applicable requirements:

- Language server.
- Formatter.
- Linter.
- Runtime or compiler.
- Required executable names.
- Installation method.
- Platform requirements.
- Verification commands.
- Required, optional, or pending status.

Do not install tools silently because a language pack references them.

Do not require every language runtime merely to start Neovim. Missing language-specific dependencies should affect only the corresponding features where practical, with clear diagnostics.

Windows dependency provisioning is handled through:

`scripts/windows/win-depend.ps1`

Tools outside the scope of that script must be installed and verified separately.

## 12. Language-Pack Acceptance Criteria

A language pack is complete only when its implementation and validation evidence support that status.

| Area | Required evidence |
|---|---|
| Filetype | Neovim assigns the expected filetype |
| Registry | The pack is discovered and its declarations are valid |
| LSP | Server definition, executable, attachment, and diagnostics are verified where applicable |
| Formatting | The intended formatter is selected and its output is checked |
| Linting | Lint behavior is validated when included |
| Tree-sitter | Required parser is available and usable |
| Dependencies | External tools and runtimes are documented and checked |
| Fixtures | Representative source files exercise real language constructs |
| Regression | Applicable automated checks and smoke tests pass |
| Status | Documentation accurately reflects the evidence |

Not every language requires a separate linter.

A language pack must not claim a capability that has not been selected, integrated, and validated.

### Status terminology

Use these terms consistently:

| Status | Meaning |
|---|---|
| Planned | Included in the agreed support scope but not implemented |
| Implemented | Configuration and required files exist |
| Validated | Defined automated and interactive checks have passed |
| Admitted | The relevant plugin or tool has passed its separate admission decision |
| Deferred | Work is intentionally postponed |
| Rejected | The candidate was evaluated and not accepted |

These statuses are not interchangeable.

An installed tool does not prove that its integration works. A configured language server does not prove that it attaches successfully. A documented plan does not prove implementation.

The status of a language pack describes its implementation and validation. Admission status for individual optional tools and plugins remains separate.

## 13. Validation Strategy

Validation must match the capability being claimed.

### Registry validation

Automated checks should verify that:

- Discovery is restricted to the project-owned `lua/langs/` directory.
- Root-level pack discovery is deterministic.
- `init.lua` is excluded from pack discovery.
- Each discovered pack satisfies the required module contract.
- Pack setup is invoked correctly.
- Invalid declarations produce visible failures.
- Duplicate metadata ownership is handled appropriately.
- Repeated initialization does not duplicate setup effects.

### LSP validation

Verify server definitions, executable availability, successful startup, buffer attachment, and expected language features separately.

### Formatting validation

Verify formatter selection, executable availability, formatted output, missing-formatter reporting, and user-preference behavior.

### Tree-sitter validation

Verify parser configuration, parser availability, syntax-tree creation, and highlighting where enabled.

### Interactive validation

Use representative source files and real projects to test language workflows that cannot be established by syntax checks alone.

A successful module load does not establish that an editor feature behaves correctly.

### Python validation exception

Python-specific smoke tests are intentionally skipped.

The documented Python status is based on its defined manual and interactive validation scope. The omission of Python-specific smoke tests must remain visible and must not be described as successful automated validation.

Manual completion shortcut configuration belongs to the completion stage and is not a Python language-pack acceptance requirement.

## 14. Implementation and Support Status

The language-support implementation status is maintained alongside the authoritative roadmap.

Stage 13 establishes the language-pack architecture and its language-specific integrations. Its completion status must not be interpreted as proof that every optional tool, plugin, or external executable is installed on every platform.

The central inventory should distinguish:

- Implemented language packs.
- Validated language capabilities.
- Additional integrations.
- External dependencies.
- Separate plugin or tool admission decisions.
- Deferred or unimplemented capabilities.

The presence of a language module does not establish that every feature associated with that language is complete.

The roadmap remains authoritative for stage status:

`docs/architecture/roadmap.md`

## 15. Documentation Ownership

This index does not replace language-specific support documentation.

| Document | Responsibility |
|---|---|
| `docs/architecture/language-support.md` | Central language inventory and support architecture |
| `docs/architecture/adding-a-language.md` | Procedure for adding language support |
| `docs/architecture/external-tools.md` | External tools, runtimes, and installation expectations |
| `docs/architecture/architecture.md` | Shared configuration architecture |
| `docs/architecture/roadmap.md` | Overall project stages and progress |
| `docs/plugins/plugin-inventory.md` | Plugin inventory and admission status |
| Language-specific support documents | Detailed implementation, configuration, dependencies, and validation |

Language-specific documentation is organized under:

`docs/languages/`

Update the central index when a language or integration is added, removed, promoted, deferred, or validated.

Do not mark a capability as complete until its dedicated documentation and validation evidence support that status.

## 16. Definition of Done

Language-support documentation and implementation are considered consistent when:

- The thirteen core language groups are represented accurately.
- The five additional integrations are represented without being confused with the core inventory.
- Language packs follow the established registry contract.
- Shared LSP, formatting, Tree-sitter, and DAP responsibilities remain centralized.
- Filetype and metadata ownership are unambiguous.
- Required language-server definitions and executables are documented.
- Formatter selection is deterministic.
- Manual formatting remains the default.
- Format-on-save and LSP formatting fallback remain disabled by default.
- Required Tree-sitter parsers are configured and their availability is verified.
- External dependencies are documented accurately.
- Missing executables are reported clearly.
- Applicable automated checks and interactive validation are recorded.
- Python-specific smoke tests remain identified as intentionally skipped.
- Language-specific documentation agrees with the implementation.
- The central index and roadmap reflect verified project status.

## Guiding Principles

> **Minimum installation. Compose the rest.**

Every language pack and additional integration must justify its responsibility, dependencies, configuration, and validation requirements.

The objective is not to support every language by default. It is to maintain a reliable, modular baseline and make additional support available through deliberate, independently validated implementation decisions.
