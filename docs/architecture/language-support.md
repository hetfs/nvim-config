# Language Support Architecture Guide

## 1. Purpose

This document defines the architecture for language and technology support in the Neovim configuration.

It establishes how language packs are organized, discovered, initialized, and integrated with shared infrastructure as the project grows.

The architecture accommodates several technology groups:

- General-purpose programming languages.
- Systems programming languages.
- Scripting and automation languages.
- Web development technologies.
- Data formats and query languages.
- Configuration languages.
- Markup and documentation technologies.
- Infrastructure and automation technologies.
- Domain-specific languages.

The objective is to support a growing technology ecosystem without turning the language registry into a collection of technology-specific configuration or duplicating shared infrastructure.

### Current implementation status

Stage 13 language support is complete.

The implemented inventory contains:

- **13 core language groups.**
- **5 additional technology integrations.**

This document distinguishes implemented capabilities from proposed architectural extensions. Describing a capability as a future direction does not mean that it is already implemented.

## 2. Architectural principles

All language support must follow these principles.

### 2.1 Independent technology packs

Each independently supported technology should have its own language-pack entry point when it has distinct configuration, tooling, or lifecycle requirements.

Examples include:

- Lua.
- Python.
- HTML.
- CSS.
- JavaScript and TypeScript.
- Rust.
- C.
- C++.
- SQL.

Technologies should not be placed in a large shared configuration module simply because they belong to the same category.

Related technologies may share implementation infrastructure without sharing their language-pack entry points.

For example, C and C++ have independent packs but can share:

- clangd integration.
- WinLibs toolchain dependencies.
- CMake workflows.
- Formatting and static-analysis tools.
- Source/header navigation helpers.

The distinction is between independent technology configuration and reusable implementation.

### 2.2 Centralized shared infrastructure

Language packs describe technology-specific requirements. Shared infrastructure owns reusable integration behavior.

| Infrastructure | Responsibility |
|---|---|
| Native LSP | Language-server configuration and activation |
| Conform | Formatting integration |
| Treesitter | Parser configuration and highlighting |
| Diagnostics | Shared diagnostic presentation |
| Completion | Completion-engine integration |
| Snippets | Shared snippet infrastructure |
| DAP | Debug Adapter Protocol infrastructure |
| Installation | External executable management |
| Validation | Configuration checks and smoke tests |

These are architectural ownership boundaries. They do not imply that every integration is implemented or available for every language.

Language packs must not initialize duplicate copies of shared infrastructure.

### 2.3 Native-first integration

Prefer Neovim's native capabilities before introducing additional plugins.

Examples include:

- Native LSP configuration and activation through `vim.lsp.config()` and `vim.lsp.enable()`.
- Native filetype detection through `vim.filetype.add()`.
- Native process execution through `vim.system()`.
- Native buffer and window APIs.
- Native diagnostics and quickfix integration.
- Native keymap and autocmd APIs.

Plugins should be introduced only when they address a concrete requirement that native functionality does not adequately cover.

Plugin management uses Neovim's native `vim.pack` mechanism.

### 2.4 Explicit dependencies

A language pack must not silently install external tools or activate unrelated technologies.

Installation, initialization, and optional integrations have separate responsibilities and explicit policies.

The installation system owns external-tool installation. Language packs consume installed tools and report missing dependencies according to their requirements.

Neovim startup must not become an external-tool installation mechanism.

Approval of a dependency does not mean that it has been installed.

### 2.5 Incremental growth

Introduce technology support when a concrete requirement exists.

Avoid:

- Empty or speculative modules.
- Premature framework-specific abstractions.
- Duplicate implementations of shared responsibilities.
- Refactoring existing packs solely to anticipate hypothetical technologies.

Extend shared infrastructure when the responsibility is genuinely shared. Otherwise, keep the implementation within the relevant technology pack.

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

C and C++ are independent packs that share appropriate tooling and workflows.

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

Framework-specific integrations remain separate considerations. A framework should receive an independent pack when its configuration, tooling, or workflows justify one.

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

Their requirements may differ substantially in formatting, validation, schema support, querying, and language-server integration.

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
- Protocol Buffers
- SQL
- Vimscript
- Regex
- WGSL
- GLSL

A domain-specific language should receive an independent pack when its configuration or workflows justify one.

Some technologies overlap multiple categories. Their implementation classification should reflect the actual language-pack organization rather than forcing them into only one conceptual category.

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

These classifications represent the Stage 13 scope and should remain consistent across the roadmap, README, and language-support documentation.

The Additional classification does not mean that an integration is incomplete or second-class. It distinguishes the core language groups from the additional technologies included in the stage.

## 5. Directory architecture

The registry discovers language-pack entry modules directly from the root of `lua/langs/`.

The following structure illustrates the current organization:

```text
lua/
└── langs/
    ├── init.lua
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

This is an architectural illustration. Actual filenames and module organization must follow the implementation and registry conventions.

It does not require creating modules for technologies that are not implemented.

### 5.1 Root-level discovery

The current registry discovers Lua files directly under:

```text
lua/langs/*.lua
```

It excludes `init.lua` and loads the remaining modules as language packs.

Consequently:

- Every independently discoverable pack must have a root-level entry module.
- A technology must not be placed only in a subdirectory when the registry is expected to discover it independently.
- Internal submodules may be introduced when a pack becomes complex.
- The root-level module remains the pack's public entry point.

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

The registry discovers `langs.rust`, not the internal modules.

### 5.2 Shared language infrastructure

Related packs may share implementation modules.

C and C++, for example, have separate entry points but can use shared C/C++ infrastructure.

That infrastructure may include:

- clangd configuration.
- Compiler and toolchain dependencies.
- Formatting and static-analysis executables.
- CMake build and execution workflows.
- Source/header navigation helpers.

Shared implementation modules must not become additional independently discovered language packs unless they represent a separately supported technology.

## 6. Language-pack contract

Every language pack must follow the public interface and metadata conventions supported by the current registry.

The following example illustrates a possible pack structure. It is not a universal schema, and its fields must not be added unless the registry and relevant consumers support them.

```lua
local M = {
  -- Declare only metadata supported by the registry.
}

function M.setup()
  -- Technology-specific initialization.
end

return M
```

Not every pack requires the same metadata or initialization logic.

Declare only what the technology needs and what the existing infrastructure consumes.

### 6.1 Metadata responsibilities

The current registry and its consumers define the accepted metadata fields and shapes.

The following table describes conceptual responsibilities, not a guarantee that every field is part of the current public contract.

| Metadata responsibility | Purpose |
|---|---|
| Formatter metadata | Identify formatter requirements for shared formatting infrastructure |
| Filetype metadata | Describe technology-specific filetypes |
| Parser metadata | Identify Treesitter parsers |
| Server metadata | Identify language-server integrations |
| Executable metadata | Describe executable requirements for relevant integrations |

Before introducing or changing a metadata field:

1. Check the registry's existing contract.
2. Identify the shared integration that consumes the field.
3. Define its accepted shape and semantics.
4. Update the relevant pack and consumer together.
5. Document the change.

Avoid adding metadata without a defined consumer.

The registry implementation remains authoritative. Documentation examples must not be treated as permission to introduce unsupported fields.

### 6.2 Private implementation

Technology-specific helpers should remain local to their pack or in explicitly shared modules.

Examples include:

- LSP-specific settings.
- Executable checks.
- FileType autocmd registration.
- Buffer-local options.
- Technology-specific commands.
- Specialized workflows.
- Optional integration configuration.

Expose public functions only when another module has a legitimate reason to call them.

### 6.3 Setup function

The pack's `setup()` function is its initialization entry point.

It should:

1. Configure technology-specific settings.
2. Register required autocmds and commands.
3. Configure technology-specific LSP behavior where appropriate.
4. Initialize supported technology-specific integrations according to the established architecture.
5. Avoid installing external tools.
6. Avoid initializing duplicate shared infrastructure.

A pack must fail visibly when its own required configuration is invalid.

Missing optional executables should be handled according to their declared optionality rather than causing unrelated configuration failures.

An unavailable optional executable does not automatically make the entire language pack optional. The pack may initialize normally while skipping the unavailable integration.

## 7. Discovery, metadata aggregation, and initialization

These are separate architectural responsibilities.

**Discovery** determines which language packs exist.

**Metadata aggregation** collects metadata exposed by discovered packs for shared infrastructure.

**Initialization** executes the setup logic of discovered packs.

**Activation policy** determines which discovered packs should initialize. User-controlled activation is a separate capability and is not currently implemented by the registry.

The current registry behavior can be summarized as follows:

- Discovery is based on root-level Lua modules.
- `init.lua` is excluded from pack discovery.
- Discovered modules provide metadata through the established pack contract.
- Shared integrations consume metadata collected by the registry.
- Every discovered pack is initialized by the current registry.
- User-controlled pack activation is not currently implemented.
- Optional executable availability is handled separately from discovery and initialization.

Independent discovery therefore does not imply user-controlled activation.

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

This diagram represents the current lifecycle at a conceptual level. The actual ordering and error-handling behavior are defined by the registry implementation.

### 7.2 Future activation model

A future registry evolution may introduce an explicit activation stage:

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

A future activation policy may support:

- Core technologies.
- Optional technologies.
- Explicitly disabled technologies.
- Technology-specific configuration.
- Dependency validation.

Do not implement activation controls until their configuration contract, defaults, and lifecycle behavior are defined.

The existing registry should remain stable unless a concrete requirement justifies changing it.

## 8. Shared tooling and dependencies

Independent language packs must not duplicate external tools or shared infrastructure.

For example, Prettier can serve several technologies:

- HTML.
- CSS.
- JavaScript.
- TypeScript.
- JSON.
- YAML.
- Markdown.

Each pack can declare its formatter requirements through the supported metadata contract, while the shared Conform integration owns formatter configuration and resolution.

Similarly:

- Treesitter remains shared infrastructure.
- The LSP client remains native.
- Completion remains centralized.
- Debugging infrastructure remains centralized.
- External-tool installation remains owned by the installation system.

### 8.1 Tool ownership

Every external executable must have a clear installation owner and dependency definition.

A shared executable must not be installed independently by every language pack.

The dependency definitions and installation scripts are the authoritative sources for installation metadata and behavior.

Language packs describe integration requirements; they do not duplicate installation logic.

A language pack may declare that an executable is required or optional, but it must not become the installation owner of that executable.

Installation ownership belongs to the centralized dependency and installation system.

### 8.2 Optional dependencies

A language pack may support optional tools.

For example, a web technology may support Emmet as an optional integration.

Optional tools must:

- Remain disabled unless explicitly enabled by the relevant configuration.
- Be checked before activation.
- Not become mandatory dependencies of unrelated packs.
- Have documented installation and activation requirements.

Optional integration availability must not be confused with language-pack discovery or initialization.

### 8.3 Installation policy

External-tool installation is explicit and belongs to the installation system.

The following rules apply:

- Do not introduce Mason as the external-tool installation manager.
- Do not install external tools automatically during Neovim startup.
- Give shared dependencies a single installation owner.
- Validate prerequisites and installed versions through the installation system.
- Keep optional tools optional unless explicitly approved as required.
- Do not duplicate installation procedures inside language packs.

A language pack may check whether an executable is available without attempting to install it.

## 9. Debugging architecture

Debugging is shared infrastructure. It is not a reason to duplicate debugger initialization inside every language pack.

Stage 14 owns the shared Debug Adapter Protocol implementation.

The shared DAP architecture owns:

- DAP plugin initialization.
- Adapter registration infrastructure.
- DAP UI lifecycle.
- Virtual text integration.
- Shared debugging keymaps.
- Common debugger behavior.

Language-specific DAP modules own only their debugger configurations.

Examples include:

- Lua uses OSV for Lua code running inside Neovim.
- C and C++ use the shared LLDB adapter configuration.

Language packs may register or load language-specific debugger configurations, but must not create separate DAP plugin instances or duplicate shared adapter infrastructure.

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

Evaluate each technology according to:

1. Configuration complexity.
2. Tooling requirements.
3. Independent initialization or activation needs.
4. Specialized workflows.
5. Shared dependencies.
6. Maintenance boundaries.

A technology such as jq may deserve its own pack if its query and transformation workflows differ substantially from ordinary structured-document editing.

Do not refactor the current language-pack organization merely to anticipate future technologies.

## 11. Technology packs versus shared infrastructure

Use the following ownership boundaries when deciding where new functionality belongs.

| Concern | Ownership |
|---|---|
| Technology-specific LSP settings | Language pack or shared server module |
| Technology-specific buffer options | Language pack |
| Technology-specific commands | Language pack or dedicated workflow module |
| Formatter selection metadata | Language pack |
| Formatter integration setup | Shared infrastructure |
| Treesitter integration setup | Shared infrastructure |
| LSP client initialization | Native LSP infrastructure |
| Language-server definitions | Shared LSP server configuration |
| Completion engine | Shared infrastructure |
| DAP initialization and UI | Shared DAP infrastructure |
| Language-specific debugger configuration | Language pack or dedicated language module |
| External-tool installation | Installation system |
| Technology initialization policy | Registry and pack configuration |
| Shared diagnostics presentation | Shared infrastructure |

These boundaries define responsibility ownership. They do not require every listed integration to exist for every technology.

Avoid both architectural extremes:

- A single enormous module containing every technology.
- Excessive fragmentation where every small configuration detail becomes a separate module.

Separate a module when doing so establishes a clear responsibility and improves maintainability.

## 12. Adding a new technology

Every new language pack should follow a consistent implementation process.

### Step 1: Classify the technology

Identify its category and determine whether it belongs in the core language groups or additional integrations.

Decide whether its requirements justify an independent pack.

### Step 2: Define the support scope

Identify the capabilities required:

- Filetype detection.
- Treesitter parser.
- Language server.
- Formatter.
- Linter.
- Completion.
- Snippets.
- Debugging.
- Specialized workflows.

Do not assume that every technology requires every capability.

### Step 3: Evaluate dependencies

Identify:

- Required executables.
- Optional executables.
- Shared tools.
- Installation methods.
- Version requirements.
- Installation ownership.

### Step 4: Create the root-level pack

Follow the current language-pack contract and the metadata conventions enforced by the registry.

### Step 5: Integrate with shared infrastructure

Use existing metadata aggregation and shared integrations.

Do not create duplicate plugin configurations or installation logic.

### Step 6: Validate independently

Test the capabilities relevant to the technology:

- Module loading.
- Metadata collection.
- Filetype detection.
- Parser availability.
- LSP activation.
- Formatter resolution.
- Executable detection.
- Technology-specific workflows.

A test should cover only capabilities that are part of the technology's declared support scope.

### Step 7: Document the technology

Record its:

- Support scope.
- Dependencies.
- Installation requirements.
- Initialization behavior.
- Optional integrations.
- Validation results.

### Step 8: Update project documentation

Keep the following consistent:

- Language-support inventory.
- Stage roadmap.
- README.
- Language-pack documentation.
- Dependency and installation documentation.
- Validation records.

Do not mark a technology complete solely because its module exists.

Implementation, automated validation, behavioral acceptance, and formal stage completion are separate states.

## 13. Architectural constraints

The following rules must remain consistent across the project:

1. Use `vim.pack` for plugin management.
2. Do not introduce Mason as the external-tool installation manager.
3. Prefer native Neovim functionality.
4. Keep independently supported language packs discoverable through root-level entry modules.
5. Keep shared infrastructure centralized.
6. Do not duplicate shared tool installation.
7. Do not silently activate optional integrations.
8. Do not create speculative technology modules.
9. Keep technology-specific configuration inside its pack or an explicitly shared module.
10. Preserve direct and visible module-loading failures.
11. Validate each technology independently.
12. Avoid changing unrelated language packs when introducing new support.
13. Keep external-tool installation separate from Neovim startup.
14. Keep language-specific debugger configuration separate from shared DAP initialization.
15. Keep the roadmap, README, and implementation status consistent.

## 14. Current implementation versus future architecture

The current implementation must remain distinguishable from the intended future architecture.

| Capability | Current state | Future direction |
|---|---|---|
| Root-level pack discovery | Implemented | Preserve |
| Pack `setup()` contract | Implemented | Preserve |
| Metadata aggregation | Implemented | Extend when needed |
| Core language groups | 13 implemented | Preserve classification |
| Additional integrations | 5 implemented | Expand when justified |
| Independent technology packs | Implemented for current inventory | Expand carefully |
| User-controlled pack activation | Not implemented by current registry | Design when required |
| Shared LSP infrastructure | Implemented | Expand carefully |
| Shared formatting infrastructure | Implemented | Expand carefully |
| Shared Treesitter infrastructure | Implemented | Expand carefully |
| Shared DAP infrastructure | Implemented separately in Stage 14 | Extend per language |
| External-tool installation | Separate installation system | Preserve centralized ownership |
| Technology-specific validation | Existing test and smoke-test infrastructure | Extend per pack |
| Additional technology support | Selectively deferred | Introduce when needed |

The current registry behavior is the implementation baseline.

Future architecture changes should be introduced only when a concrete requirement justifies them.

### 14.1 Stage relationship

Language support and debugging are separate workstreams.

- Stage 13 establishes language packs and their language-specific integrations.
- Stage 14 establishes shared DAP infrastructure and language-specific debugger configurations.
- A language can have complete LSP and formatting support without having a debugger configured.
- A debugger integration must not be treated as implemented merely because its language pack exists.

## 15. Final architectural direction

The long-term architecture consists of three layers.

**Layer 1: Technology packs**

Each independently supported technology owns its configuration and exposes metadata through the established pack contract.

**Layer 2: Language registry**

The registry discovers packs, loads their modules, and aggregates their metadata. Contract validation and user-controlled activation may be introduced as deliberate future capabilities.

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

This architecture allows the project to grow across programming languages, systems languages, scripting languages, web technologies, data formats, infrastructure tools, and domain-specific languages.

Growth should come from independently maintained technology packs and reusable shared infrastructure, not increasingly large category-specific modules.

**Implementation policy:** Maintain the existing 13 core language groups and 5 additional integrations as the completed Stage 13 baseline. Introduce new technologies and architectural changes only when concrete requirements justify them. Keep discovery, metadata aggregation, initialization, activation policy, installation, and shared infrastructure as distinct responsibilities.
