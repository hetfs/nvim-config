# Language Support Architecture Guide

## 1. Purpose

This document defines the long-term architecture for language and technology support in the Neovim configuration.

It provides a reference for adding, organizing, discovering, activating, and maintaining language packs as the project grows.

The architecture accommodates different technology groups, including:

- General-purpose programming languages.
- Systems programming languages.
- Scripting and automation languages.
- Web development technologies.
- Data formats and query languages.
- Configuration languages.
- Markup and document languages.
- Infrastructure and automation technologies.
- Frameworks and domain-specific languages.

The goal is to support a growing technology ecosystem without turning the language registry into a collection of technology-specific configuration or duplicating shared infrastructure.

### Current implementation status

Stage 13 language support is complete.

The current implementation contains:

- **13 core language groups.**
- **5 additional language integrations.**

The architecture described in this document distinguishes implemented capabilities from planned extensions. An architectural recommendation does not automatically mean that its corresponding functionality has been implemented.

## 2. Architectural principles

All language support should follow these principles.

### 2.1 Independent technology packs

Each technology should have an independent language pack when it has distinct configuration, tooling, or lifecycle requirements.

Examples of independently configured technologies include:

- Lua.
- Python.
- HTML.
- CSS.
- JavaScript and TypeScript.
- Rust.
- C.
- C++.
- SQL.

A technology should not need to share a large configuration module with unrelated technologies simply because they belong to the same category.

Related technologies may share infrastructure without sharing their language-pack entry points.

For example:

- C and C++ have independent language packs.
- Both use the shared clangd integration.
- Both share the WinLibs toolchain.
- Both use the shared CMake workflow.
- Both use shared C/C++ formatting and analysis tools.

### 2.2 Centralized shared infrastructure

Language packs describe their technology-specific requirements.

Shared infrastructure remains centralized.

| Infrastructure | Responsibility |
|---|---|
| Native LSP | Language-server configuration and activation |
| Conform | Formatting integration |
| Treesitter | Parser installation and highlighting |
| Diagnostics | Diagnostic presentation and configuration |
| Completion | Completion-engine integration |
| Snippets | Shared snippet infrastructure |
| DAP | Debug Adapter Protocol infrastructure |
| Installation | External executable management |
| Validation | Smoke tests and configuration validation |

These responsibilities describe architectural ownership. They do not imply that every integration is currently implemented or available to every language pack.

A language pack must not install or initialize a second copy of shared infrastructure.

### 2.3 Native-first integration

Prefer Neovim's native capabilities before introducing additional plugins.

Examples:

- Native LSP client through `vim.lsp.config()` and `vim.lsp.enable()`.
- Native filetype detection through `vim.filetype.add()`.
- Native process execution through `vim.system()`.
- Native buffer and window APIs.
- Native diagnostics and quickfix integration.
- Native keymap and autocmd APIs.

Plugins should solve a clearly identified requirement that native functionality does not adequately cover.

Plugin management uses Neovim's native `vim.pack` mechanism.

### 2.4 Explicit dependencies

A language pack must not silently install tools or activate unrelated technologies.

Installation, activation, and optional features must have explicit policies.

Approval is not installation.

The installation system owns external-tool installation. Language packs consume installed tools and report missing dependencies according to their requirements.

Neovim startup must not become an external-tool installation mechanism.

### 2.5 Incremental growth

New technology support should be introduced when needed.

Do not create empty modules, speculative abstractions, or framework-specific infrastructure before there is a concrete requirement.

Prefer extending an existing shared integration when the responsibility is genuinely shared.

## 3. Technology classification

Technology categories provide an organizational reference. They do not determine whether technologies must share a language pack.

### 3.1 General-purpose programming languages

Examples:

- Lua
- Python
- Java
- C#
- Go
- Ruby
- PHP
- Kotlin
- Swift
- Dart

**Current implementation:**

- Lua — Core.
- Python — Core.
- Go — Additional integration.

Java, Kotlin, Swift, Ruby, PHP, C#, and Dart remain future candidates.

### 3.2 Systems programming languages

Examples:

- C
- C++
- Rust
- Zig
- Assembly
- Objective-C

**Current implementation:**

- C — Core.
- Rust — Core.
- C++ — Additional integration.

Zig, Assembly, and Objective-C remain future candidates.

C and C++ are independent language packs sharing appropriate infrastructure.

### 3.3 Scripting and automation languages

Examples:

- Bash
- Zsh
- Fish
- PowerShell
- Nushell
- Perl
- Tcl

**Current implementation:**

- PowerShell — Core.
- Shell — Core.

Additional shell technologies may be introduced when their distinct requirements justify separate support.

### 3.4 Web development technologies

**Markup**

- HTML
- XML
- SVG

**Stylesheets**

- CSS
- SCSS
- Sass
- Less

**JavaScript ecosystem**

- JavaScript
- TypeScript
- JSX
- TSX

**Frameworks and component technologies**

- Vue
- Svelte
- Astro
- Angular templates
- Web Components

**Current implementation:**

- HTML — Core.
- CSS — Core.
- JavaScript/TypeScript — Core.

Framework-specific integrations remain separate considerations. A framework should receive an independent pack when its configuration and tooling justify one.

### 3.5 Data formats and query technologies

**Structured data**

- JSON
- JSONC
- JSON5
- YAML
- TOML
- XML

**Configuration formats**

- INI
- Properties
- HCL
- Nix

**Tabular data**

- CSV
- TSV

**Query and transformation**

- jq
- yq
- JMESPath

**Schemas and specifications**

- JSON Schema
- CUE
- OpenAPI
- AsyncAPI
- Protocol Buffers

**Data query languages**

- SQL
- GraphQL

**Current implementation:**

- JSON — Core.
- TOML — Core.
- YAML — Core.
- SQL — Additional integration.

Other data formats and query technologies remain future candidates.

These technologies may have different requirements for formatting, validation, schema support, querying, and language servers.

### 3.6 Markup and documentation technologies

Examples:

- Markdown
- MDX
- reStructuredText
- AsciiDoc
- LaTeX
- Typst

**Current implementation:**

- Markdown — Core.
- MDX — Additional integration.

Other documentation formats remain future candidates.

### 3.7 Infrastructure and configuration technologies

Examples:

- Dockerfile
- Docker Compose
- Kubernetes manifests
- Helm templates
- Terraform
- Ansible
- Packer
- CloudFormation

**Current implementation:**

- Docker — Additional integration.

Terraform, Kubernetes, Helm, Ansible, and other infrastructure technologies remain future candidates unless separately introduced.

### 3.8 Domain-specific languages

Examples:

- GraphQL
- Protobuf
- SQL
- Vimscript
- Regex
- WGSL
- GLSL

A domain-specific language should receive an independent pack when its support requires distinct configuration or workflows.

Some technologies overlap multiple categories. Their implementation classification should reflect the project's actual language-pack organization rather than forcing them into only one conceptual category.

## 4. Current language-pack inventory

The Stage 13 implementation is organized into two classifications.

### 4.1 Core language groups

| # | Language group | Classification |
|---:|---|---|
| 1 | C | Core |
| 2 | CSS | Core |
| 3 | HTML | Core |
| 4 | JavaScript/TypeScript | Core |
| 5 | JSON | Core |
| 6 | Lua | Core |
| 7 | Markdown | Core |
| 8 | PowerShell | Core |
| 9 | Python | Core |
| 10 | Rust | Core |
| 11 | Shell | Core |
| 12 | TOML | Core |
| 13 | YAML | Core |

### 4.2 Additional integrations

| # | Technology | Classification |
|---:|---|---|
| 1 | C++ | Additional |
| 2 | Docker | Additional |
| 3 | Go | Additional |
| 4 | MDX | Additional |
| 5 | SQL | Additional |

These classifications are part of the Stage 13 scope and must remain consistent across the roadmap, README, and language-support documentation.

The classification does not mean that additional integrations are second-class implementations. It distinguishes the core language groups from the additional technologies included in the stage.

## 5. Directory architecture

The registry discovers language-pack entry modules from the root of `lua/langs/`.

Recommended structure:

```text
lua/
└── langs/
    ├── init.lua
    │
    ├── c.lua
    ├── cpp.lua
    ├── css.lua
    ├── docker.lua
    ├── go.lua
    ├── html.lua
    ├── javascript.lua
    ├── json.lua
    ├── lua.lua
    ├── markdown.lua
    ├── mdx.lua
    ├── powershell.lua
    ├── python.lua
    ├── rust.lua
    ├── shell.lua
    ├── sql.lua
    ├── toml.lua
    └── yaml.lua
```

This illustrates the root-level entry-point organization. Actual filenames must follow the existing implementation and registry conventions.

It is not a requirement to create additional modules for technologies that are not currently implemented.

### 5.1 Root-level discovery

The current registry discovers Lua files directly under:

```text
lua/langs/*.lua
```

It excludes `init.lua` and loads the remaining modules as language packs.

Therefore:

- Every independently discoverable pack must have a root-level entry module.
- A technology must not be hidden in a subdirectory if the registry is expected to discover it independently.
- Internal submodules may be used when a pack becomes complex.
- The root-level module remains the public entry point.

For example:

```text
lua/langs/
├── init.lua
├── rust.lua
└── rust/
    ├── lsp.lua
    ├── formatting.lua
    └── debugging.lua
```

The registry discovers `langs.rust`, not its internal modules.

### 5.2 Shared language infrastructure

Related language packs may share implementation modules.

For example, C and C++ have separate language-pack entry points but share C/C++ infrastructure.

The shared infrastructure may include:

- clangd configuration.
- Compiler and toolchain dependencies.
- Formatting and static-analysis executables.
- CMake build and execution workflows.
- Source/header navigation helpers.

Shared modules must not become additional independently discovered language packs unless they implement a separate technology.

## 6. Language pack contract

Every language pack must follow the public interface and metadata conventions supported by the current registry.

The following example illustrates the contract. It is not a requirement for every pack to declare every field. The actual metadata schema and accepted shapes are defined by the registry implementation.

```lua
local M = {
  formatters = {},
  filetypes = {},
  parsers = {},
  servers = {},
  executables = {},
}

function M.setup()
  -- Technology-specific initialization.
end

return M
```

Not every pack needs every metadata field.

Only declare metadata that the technology actually requires.

### 6.1 Metadata responsibilities

| Field | Purpose |
|---|---|
| `formatters` | Formatter configuration consumed by shared formatting infrastructure |
| `filetypes` | Technology-specific filetype metadata |
| `parsers` | Treesitter parser names |
| `servers` | Language-server identifiers |
| `executables` | Executable requirements for relevant integrations |

Metadata must follow the conventions enforced by the existing registry.

Avoid adding fields without defining their purpose and consumer.

The registry remains the authority for accepted metadata shapes. Documentation examples must not be treated as permission to introduce unsupported fields.

### 6.2 Private implementation

Technology-specific helpers should remain local to their pack.

Examples:

- LSP configuration.
- Executable checks.
- FileType autocmd registration.
- Buffer-local options.
- Technology-specific commands.
- Specialized workflows.
- Optional integration configuration.

Only expose public functions when another module has a legitimate reason to call them.

### 6.3 Setup function

The `setup()` function is the pack's initialization entry point.

It should:

1. Configure technology-specific settings.
2. Register required autocmds and commands.
3. Configure technology-specific LSP behavior.
4. Activate supported integrations according to the pack's activation policy.
5. Avoid installing external tools.
6. Avoid initializing duplicate shared infrastructure.

A pack must fail visibly when its own required configuration is invalid.

Missing optional executables should be handled according to the declared optionality policy rather than causing unrelated configuration failures.

A missing optional executable does not automatically make its entire language pack optional. The pack may still initialize while skipping the unavailable integration.

## 7. Discovery, metadata aggregation, and activation

These are separate architectural responsibilities.

**Discovery** determines which language packs exist.

**Metadata aggregation** collects the metadata exposed by discovered packs for shared infrastructure.

**Activation** determines which discovered packs should initialize.

The current registry discovers root-level modules, loads their returned tables, and calls each discovered pack's `setup()` function.

The current behavior can therefore be summarized as:

- Discovery is based on root-level Lua modules.
- `init.lua` is excluded from language-pack discovery.
- Discovered modules provide their metadata through the established pack contract.
- Shared integrations consume the metadata collected by the registry.
- Every discovered pack is initialized by the current registry.
- User-controlled pack activation is not currently implemented.
- Optional executable availability is handled separately from pack discovery and initialization.

Independent discovery does not yet imply user-controlled activation.

### 7.1 Current registry lifecycle

```text
                 Language registry
                         |
                  Discover packs
                         |
                  Load pack modules
                         |
                 Collect metadata
                         |
                 Initialize packs
                         |
              +----------+----------+
              |          |          |
             Lua       Python      Rust
              |          |          |
            setup()    setup()     setup()
```

### 7.2 Future activation model

A future registry evolution may distinguish discovery from initialization:

```text
                 Language registry
                         |
                  Discover packs
                         |
                 Validate contracts
                         |
                 Aggregate metadata
                         |
                 Resolve activation
                         |
              +----------+----------+
              |          |          |
             Lua       Python      Rust
              |          |          |
            setup()    setup()     setup()
```

A future activation policy should support:

- Core technologies.
- Optional technologies.
- Explicitly disabled technologies.
- Technology-specific configuration.
- Dependency validation.

Do not implement activation controls until their configuration contract is defined.

The existing registry should remain stable unless a concrete requirement justifies changing its behavior.

## 8. Shared tooling and dependencies

Independent language packs must not result in duplicated external tools or shared infrastructure.

For example, Prettier can serve several technologies:

- HTML.
- CSS.
- JavaScript.
- TypeScript.
- JSON.
- YAML.
- Markdown.

Each pack can declare its formatter metadata while the shared Conform integration resolves the configuration.

Similarly:

- Treesitter remains a shared plugin.
- The LSP client remains native.
- Completion remains centralized.
- Debugging infrastructure remains centralized.
- External tool installation remains managed by the installation system.

### 8.1 Tool ownership

Each external executable should have a clear installation owner and dependency definition.

A shared executable must not be installed independently by every language pack.

The installation manifest and existing installation scripts remain the authoritative sources for installation metadata and behavior.

Language packs describe integration requirements, not duplicate installation logic.

A language pack may declare that an executable is required or optional, but it must not become the installation owner of that executable.

Installation ownership belongs to the centralized dependency and installation system.

### 8.2 Optional dependencies

A language pack may support optional tools.

For example, a web technology may support Emmet as an optional integration.

Optional tools must:

- Remain disabled unless explicitly enabled.
- Be checked before activation.
- Not become mandatory dependencies of unrelated packs.
- Be documented with their installation and activation requirements.

Optional integration availability must not be confused with language-pack activation.

### 8.3 Installation policy

External-tool installation is explicit and belongs to the installation system.

The following rules apply:

- No Mason package management.
- No automatic external-tool installation during Neovim startup.
- Shared dependencies have a single installation owner.
- Installation scripts should validate prerequisites and installed versions.
- Optional tools remain optional unless explicitly approved as required.
- Language packs must not duplicate installation procedures.

A language pack may validate that an executable is available without attempting to install it.

## 9. Debugging architecture

Debugging is shared infrastructure, not a reason to duplicate debugger configuration inside every language pack.

Stage 14 owns the shared Debug Adapter Protocol implementation.

The shared DAP architecture owns:

- DAP plugin initialization.
- Adapter registration.
- DAP UI lifecycle.
- Virtual text.
- Shared debugging keymaps.
- Common debugger behavior.

Language-specific DAP modules own only their debugger configurations.

For example:

- Lua uses OSV for Lua running inside Neovim.
- C and C++ use the shared LLDB adapter configuration.

Language packs may register or load their language-specific DAP configurations, but must not create separate DAP plugin instances or duplicate shared adapter infrastructure.

The existence of a language pack does not imply that its debugging integration is implemented.

Debugging support must be documented and validated independently from LSP, formatting, and compilation support.

## 10. Data and structured-format evolution

Structured data and query technologies should be organized according to their actual implementation and maintenance requirements.

Current core integrations include:

- JSON.
- TOML.
- YAML.

Additional data and query technologies may include:

- XML.
- CSV and TSV.
- JSON Schema.
- CUE.
- yq.
- jq.
- SQL.
- GraphQL.
- OpenAPI.
- Protocol Buffers.
- HCL.
- INI.

Do not assume that every technology belongs permanently in one grouped data module.

Evaluate each technology based on:

1. Configuration complexity.
2. Tooling requirements.
3. Independent activation needs.
4. Specialized workflows.
5. Shared dependencies.
6. Maintenance boundaries.

A technology such as jq may deserve its own pack if its query and transformation workflow differs substantially from ordinary structured-document editing.

The current language-pack organization should not be refactored merely to anticipate future technologies.

## 11. Technology pack versus shared infrastructure

The following distinction should guide future implementation decisions.

| Concern | Ownership |
|---|---|
| Technology-specific LSP settings | Language pack or shared server module |
| Technology-specific buffer options | Language pack |
| Technology-specific commands | Language pack or dedicated workflow module |
| Formatter selection metadata | Language pack |
| Formatter plugin setup | Shared infrastructure |
| Treesitter plugin setup | Shared infrastructure |
| LSP client initialization | Native LSP infrastructure |
| Language-server definitions | Shared LSP server configuration |
| Completion engine | Shared infrastructure |
| DAP initialization and UI | Shared DAP infrastructure |
| Language-specific debugger configuration | Language pack |
| External tool installation | Installation system |
| Technology activation policy | Registry and pack configuration |
| Shared diagnostics presentation | Shared infrastructure |

These ownership boundaries describe where responsibilities belong. They do not require every listed integration to exist for every technology.

The goal is to avoid two architectural extremes:

- A single enormous module containing every technology.
- Excessive fragmentation where every small configuration detail becomes a separate module.

A module should be separated when it has a clear responsibility and improves maintainability.

## 12. Adding a new technology

Every new language pack should follow a consistent implementation process.

### Step 1: Classify the technology

Identify its category and determine whether it belongs in the core language groups or the additional integrations.

Determine whether it needs an independent pack.

### Step 2: Define the support scope

Identify the required capabilities:

- Filetype detection.
- Treesitter parser.
- Language server.
- Formatter.
- Linter.
- Completion.
- Snippets.
- Debugging.
- Specialized workflows.

Do not assume every technology requires every capability.

### Step 3: Evaluate dependencies

Identify:

- Required executables.
- Optional executables.
- Shared tools.
- Installation methods.
- Version requirements.
- Installation ownership.

### Step 4: Create the root-level pack

Follow the language-pack contract and the metadata conventions enforced by the current registry.

### Step 5: Integrate with shared infrastructure

Use existing metadata aggregation and shared integrations.

Do not create duplicate plugin configurations or installation logic.

### Step 6: Validate independently

Test:

- Module loading.
- Metadata collection.
- Filetype detection.
- Parser availability.
- LSP activation.
- Formatter resolution.
- Executable detection.
- Technology-specific workflows.

### Step 7: Document the technology

Record its support scope, dependencies, installation instructions, activation behavior, and validation results.

### Step 8: Update project documentation

Keep the following consistent:

- Language-support inventory.
- Stage roadmap.
- README.
- Language-pack documentation.
- Dependency and installation documentation.
- Validation records.

Do not mark a technology complete solely because its module exists. Implementation, validation, and formal stage completion are separate states.

## 13. Architectural constraints

The following rules should remain consistent across the project.

1. Use `vim.pack` for plugin management.
2. Do not introduce Mason.
3. Prefer native Neovim functionality.
4. Keep language packs independently discoverable.
5. Keep shared infrastructure centralized.
6. Do not duplicate shared tool installation.
7. Do not silently activate optional integrations.
8. Do not create speculative technology modules.
9. Keep technology-specific configuration inside its pack or an explicitly shared module.
10. Preserve direct and visible module-loading failures.
11. Validate each technology independently.
12. Avoid changing unrelated language packs when introducing new support.
13. Keep external-tool installation separate from Neovim startup.
14. Keep language-specific debugging configuration separate from shared DAP initialization.
15. Keep the roadmap, README, and implementation status consistent.

## 14. Current implementation versus future architecture

It is important to distinguish the current implementation from the intended future architecture.

| Capability | Current state | Future direction |
|---|---|---|
| Root-level pack discovery | Implemented | Preserve |
| Pack `setup()` contract | Implemented | Preserve |
| Metadata aggregation | Implemented | Extend only when needed |
| Core language groups | 13 implemented | Preserve classification |
| Additional integrations | 5 implemented | Expand when justified |
| Independent technology packs | Implemented for current inventory | Expand carefully |
| User-controlled pack activation | Not implemented by current registry | Design later |
| Shared LSP infrastructure | Implemented | Expand carefully |
| Shared formatting infrastructure | Implemented | Expand carefully |
| Shared Treesitter infrastructure | Implemented | Expand carefully |
| Shared DAP infrastructure | Implemented separately in Stage 14 | Extend per language |
| External tool installation | Separate installation system | Preserve centralized ownership |
| Technology-specific validation | Existing test and smoke-test infrastructure | Extend per pack |
| Additional technology support | Selectively deferred | Introduce when needed |

The current registry behavior remains the implementation baseline.

Future architecture changes should be introduced only when a concrete requirement justifies them.

### 14.1 Stage relationship

Language support and debugging are separate workstreams.

- Stage 13 establishes language packs and their language-specific integrations.
- Stage 14 establishes shared DAP infrastructure and language-specific debugger configurations.
- A language can have complete LSP and formatting support without having a debugger configured.
- A debugger integration must not be treated as implemented merely because its language pack exists.

## 15. Final architectural direction

The long-term architecture is based on three layers.

**Layer 1: Technology packs**

Each independently supported technology owns its configuration and metadata.

**Layer 2: Language registry**

The registry discovers packs and aggregates their metadata. Contract validation and user-controlled activation may be introduced as deliberate future capabilities.

**Layer 3: Shared infrastructure**

Common integrations such as LSP, formatting, Treesitter, completion, diagnostics, debugging, and installation remain centralized.

```text
                   Technology packs
                          |
        +-----------------+-----------------+
        |                 |                 |
       Lua              Python             Rust
        |                 |                 |
       HTML               CSS          JavaScript
        |                 |                 |
       SQL               Docker          Markdown
        +-----------------+-----------------+
                          |
                   Language registry
                          |
                Shared metadata aggregation
                          |
          +---------------+---------------+
          |               |               |
         LSP          Formatting       Treesitter
          |               |               |
          +---------------+---------------+
                          |
                   Shared DAP
                          |
                 Neovim configuration
```

The architecture allows the project to grow across programming languages, systems languages, scripting languages, web technologies, data formats, infrastructure tools, and domain-specific languages.

The architecture should grow through independently maintained technology packs and reusable shared infrastructure, not through increasingly large category-specific modules.

**Implementation policy:** Maintain the existing 13 core language groups and 5 additional integrations as the completed Stage 13 baseline. Introduce new technologies and architectural changes only when a concrete requirement justifies them. Keep discovery, metadata aggregation, activation, installation, and shared infrastructure as distinct responsibilities.
