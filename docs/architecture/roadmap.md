# Roadmap

## Table of Contents

- [Current Status](#current-status)
- [Stage Governance](#stage-governance)
- [Stage 13 — Language Packs](#stage-13--language-packs)
  - [Objective](#objective)
  - [Language Support Overview](#language-support-overview)
  - [Core Language Baseline](#core-language-baseline)
  - [Additional Integrations](#additional-integrations)
  - [Future Language Support](#future-language-support)
  - [Scope](#scope)
  - [Completion Criteria](#completion-criteria)
  - [Implementation Boundaries](#implementation-boundaries)
  - [Stage Closeout](#stage-closeout)
- [Stage 14 — Debugging (DAP)](#stage-14--debugging-dap)
  - [Objective](#objective-1)
  - [Selected Components](#selected-components)
  - [Current Architecture](#current-architecture)
  - [Language Coverage](#language-coverage)
  - [Implemented Workflows](#implemented-workflows)
  - [Validation Results](#validation-results)
  - [Remaining Scope](#remaining-scope)
  - [Implementation Boundaries](#implementation-boundaries-1)
  - [Completion Criteria](#completion-criteria-1)
  - [Stage Closeout](#stage-closeout-1)
- [Stage 15 — Development Workflows](#stage-15--development-workflows)
  - [Objective](#objective-2)
  - [Selected Integration](#selected-integration)
  - [Scope](#scope-2)
  - [Implementation Boundaries](#implementation-boundaries-2)
  - [Completion Criteria](#completion-criteria-2)
  - [Stage Closeout](#stage-closeout-2)

---

## Current Status

The project follows a 31-stage implementation roadmap. Implementation progress, validation results, and formal stage acceptance are tracked independently.

### Completed stages

- **Stages 01–03:** Complete.
- **Stages 05–09:** Complete. Stage 09, including the native LSP and LazyDev implementation and its defined validation, is formally closed.
- **Stage 11 — Format and Lint:** Complete. The defined manual formatting workflows and automated validation have passed. Python's Ruff native LSP lint integration was also implemented and validated as part of the Python language pack.
- **Stage 13 — Language Packs:** Complete. All 13 core language groups and 5 additional integrations have been implemented and validated.
- **Stages 21–22:** Complete. Acceptance tests have passed.
- **Stages 27–28:** Complete. Acceptance tests have passed.

### In-progress stages

- **Stage 04 — Native Workflows:** In progress. The native commenting workflow remains unresolved. The stage must remain open until all outstanding requirements are implemented and validated.
- **Stage 10 — Completion and Snippets:** Implementation complete; interactive verification in progress. Completion, snippet expansion, and related behavior must be verified before formal closeout.
- **Stage 12 — Git, Root, and Sessions:** In progress. Gitsigns, `project.nvim`, and `mini.sessions` are implemented. Interactive validation of Git workflows, project navigation, and session save/restore has passed. Stage 12 smoke tests also pass on Neovim 0.12.6. Documentation, dependency and keymap alignment, and remaining closeout requirements are outstanding.
- **Stage 14 — Debugging (DAP):** Core implementation complete for Lua, C, and C++. All nine reported DAP tests pass. Additional language integrations, dependency documentation, cross-platform validation, and formal acceptance remain outstanding.
- **Stage 15 — Development Workflows:** CodeCompanion configuration work is complete. Formal acceptance remains pending.

### Planned and reserved stages

- **Stage 16:** Reserved. Scope has not been defined.
- **Stages 29–31:** Planned.

### Implemented stages awaiting acceptance

- **Stages 17–20:** Implemented; behavioral or runtime acceptance remains outstanding.
- **Stages 23–26:** Implemented; behavioral or visual acceptance remains outstanding.

### Status summary

| Stage | Scope | Status |
|---|---|---|
| 01–03 | Foundation and modular configuration | Complete |
| 04 | Native Workflows | In progress |
| 05–09 | Plugin management, discovery, navigation, Tree-sitter, and LSP | Complete |
| 10 | Completion and Snippets | Implementation complete; verification in progress |
| 11 | Format and Lint | Complete |
| 12 | Git, Root, and Sessions | In progress |
| 13 | Language Packs | Complete |
| 14 | Debugging (DAP) | Core implementation validated; broader acceptance outstanding |
| 15 | Development Workflows | Configuration complete; acceptance pending |
| 16 | Reserved | Scope undefined |
| 17–20 | Later roadmap stages | Implemented; acceptance outstanding |
| 21–22 | Later roadmap stages | Complete |
| 23–26 | Later roadmap stages | Implemented; acceptance outstanding |
| 27–28 | Later roadmap stages | Complete |
| 29–31 | Later roadmap stages | Planned |

---

## Stage Governance

Stage completion is determined by its defined implementation, validation, and formal closeout requirements.

Progress in later stages must not be used to imply that outstanding requirements in earlier stages have been resolved.

### Status and dependency rules

- Completing Stage 12 does not reopen or change the completion status of Stage 09.
- Completing Stage 13 does not close Stage 10 or resolve its outstanding verification requirements.
- Stage 13 does not change the completion status of Stage 11.
- Additional language-specific integrations do not change the established core language baseline.
- Future language candidates do not count toward completed core or additional integrations.
- Configuration files or successful startup alone do not establish stage completion.
- Plugin admission does not establish successful installation or behavioral acceptance.
- Keymap registration does not establish that the associated workflow operates correctly.
- Passing tests in a later stage does not automatically satisfy the acceptance criteria of an earlier stage.
- Successful validation of selected DAP integrations does not establish completion of every planned Stage 14 debugger integration.
- Cross-platform compatibility must not be assumed from validation on a single operating system.

### Stage maintenance

Update this roadmap whenever a stage formally changes status.

Every stage must maintain a clear distinction between:

1. **Implementation:** The required configuration and functionality exist.
2. **Validation:** The defined automated and interactive checks have passed.
3. **Formal closeout:** All stage requirements and acceptance criteria have been satisfied.

Do not mark a stage complete solely because its configuration loads or its implementation appears functional.

---

# Stage 13 — Language Packs

<badge color="success">Complete</badge>

## Objective

Extend the configuration to support selected programming languages, markup formats, and development tooling environments while maintaining modular language support, explicit dependencies, and a clear separation between Neovim configuration and external tool installation.

## Language Support Overview

Stage 13 covers 13 core language groups and 5 additional integrations.

| Classification | Count |
|---|---:|
| Core language groups | 13 |
| Additional integrations | 5 |
| **Total implemented integrations** | **18** |

Four additional languages are identified as future candidates. They are not included in the current implementation count or Stage 13 completion criteria.

## Core Language Baseline

The core baseline consists of the following 13 language groups.

### Core language inventory

| Language Group | Classification | Status |
|---|---|---|
| C | Core | Complete |
| CSS | Core | Complete |
| HTML | Core | Complete |
| JavaScript/TypeScript | Core | Complete |
| JSON | Core | Complete |
| Lua | Core | Complete |
| Markdown | Core | Complete |
| PowerShell | Core | Complete |
| Python | Core | Complete |
| Rust | Core | Complete |
| Shell | Core | Complete |
| TOML | Core | Complete |
| YAML | Core | Complete |

### Baseline requirements

- C is classified as a core language group, not an additional integration.
- CSS and HTML are core language groups, not optional integrations.
- Rust is part of the core baseline.
- TOML is part of the core baseline and must appear in the language index and supporting documentation.
- The original 11-language implementation order remains unchanged.
- TOML and C are additional completed core entries and do not alter the agreed implementation order of the original 11 language groups.

The alphabetical presentation above is for documentation consistency. It does not redefine the historical implementation sequence.

## Additional Integrations

The following five integrations extend the configuration without changing the core language baseline.

| Language / Integration | Classification | Status |
|---|---|---|
| C++ | Additional | Complete |
| Docker | Additional | Complete |
| Go | Additional | Complete |
| MDX | Additional | Complete |
| SQL | Additional | Complete |

### Classification requirements

- C++ remains separate from C.
- Reclassifying C as a core language does not automatically change the classification of C++.
- MDX remains an additional integration alongside Markdown.
- Go remains an additional integration and does not change the core language baseline.
- Additional integrations retain their established implementation order and independent classification.

## Future Language Support

The following languages are identified as potential future additions.

| Language | Classification | Status |
|---|---|---|
| Java | Future | Planned |
| Kotlin | Future | Planned |
| Swift | Future | Planned |
| Zig | Future | Planned |

These languages are not part of the current Stage 13 implementation scope.

### Admission requirements

Each candidate requires a separate evaluation covering:

- Configuration ownership and modularity.
- External executable dependencies.
- Formatters and linters.
- Language-server support.
- Platform compatibility.
- Runtime and tooling requirements.
- Tree-sitter parser availability.
- Validation and acceptance criteria.

Future language candidates must not be counted as implemented core language groups or additional integrations until their implementation is approved and validated.

## Scope

Stage 13 covers the following responsibilities:

- Maintain the established 13-language core baseline.
- Maintain the 5 additional integrations separately from the core baseline.
- Track future language candidates independently.
- Preserve the agreed implementation order.
- Document language servers, formatters, linters, parsers, schemas, and required external tools.
- Keep language-specific configuration modular and independently maintainable.
- Reuse the native LSP registry and activation architecture established in Stage 09.
- Use Conform for approved formatting workflows.
- Keep external executable installation and updates separate from Neovim plugin installation.
- Validate language-specific workflows independently.
- Maintain Markdown and MDX as distinct but related integrations.
- Preserve the classification distinction between C and C++.

## Completion Criteria

Stage 13 is considered complete when the following requirements are satisfied:

- [x] All 13 core language groups are implemented.
- [x] All 5 additional integrations are implemented.
- [x] Each language or integration has clearly defined configuration and responsibility boundaries.
- [x] Language-server configuration uses the established native LSP architecture where applicable.
- [x] Formatting and linting responsibilities are explicitly defined and do not conflict.
- [x] Required external tools are documented and available in the validation environment.
- [x] Applicable parser, language-server, diagnostic, formatting, and other language-specific workflows are validated.
- [x] Language-specific configuration passes syntax and formatting checks.
- [x] The language index and supporting documentation reflect the actual implementation.
- [x] The configuration avoids installing unrelated tools by default.
- [x] Additional integrations remain separate from the core language baseline.
- [x] Future language candidates remain outside the completed implementation count until formally admitted.

## Implementation Boundaries

The following boundaries preserve the architecture and prevent unrelated stages from being reopened:

- Stage 13 does not reopen the completed Stage 09 LSP foundation.
- Stage 13 does not reopen Stage 10's completion and snippet implementation.
- Language-specific lint integration may be implemented within an individual language pack. Every language does not need to use the same linting workflow.
- Formatting remains manual by default. Do not introduce format-on-save or LSP formatting fallback without a separate architectural decision.
- Do not introduce Mason or Neovim-side external tool installation.
- Keep external executable installation and updates separate from Neovim plugin installation.
- Changes to completion mappings or Blink configuration belong to Stage 10.
- Additional integrations must not modify the core language baseline.
- C is a core language group.
- C++ remains an additional integration.
- MDX remains an additional integration, not a core language group.
- Zig, Kotlin, Swift, and Java remain future language candidates until separately approved and implemented.

## Stage Closeout

**Stage 13 is complete.**

All 13 core language groups and all 5 additional integrations have been implemented and validated.

The four future language candidates are tracked separately and do not affect the completed status of Stage 13.

---

# Stage 14 — Debugging (DAP)

<badge color="warning">In Progress</badge>

**Implementation status:** Core implementation complete; additional integrations and formal acceptance outstanding.

## Objective

Integrate the Debug Adapter Protocol (DAP) into the existing Neovim configuration for applicable languages and runtimes supported by Stage 13.

The implementation must provide a modular debugging architecture without coupling debugger configuration to language-server configuration or introducing unnecessary dependencies.

The implementation should support reusable shared debugging infrastructure while keeping language-specific launch and attach configurations independent.

## Selected Components

The following components have been selected and integrated into the current implementation.

| Component | Responsibility | Status |
|---|---|---|
| `nvim-dap` | Core Debug Adapter Protocol client | Implemented |
| `nvim-dap-ui` | Debugging interface | Implemented |
| `nvim-nio` | Asynchronous dependency for DAP UI | Implemented |
| `nvim-dap-virtual-text` | Inline variable and expression information | Implemented |
| OSV | Debugging Lua code running inside Neovim | Implemented |
| `lldb-dap` | Native C and C++ debugging adapter | Implemented |

The selected plugins are managed through Neovim's native `vim.pack` workflow.

External debugger executables remain independent dependencies. Plugin installation does not install or configure those executables automatically.

## Current Architecture

The DAP implementation separates shared debugging infrastructure, adapter registration, language-specific configurations, plugin initialization, and user-facing keymaps.

### Configuration structure

```text
lua/
├── config/
│   ├── dap/
│   │   ├── adapters.lua
│   │   └── setup.lua
│   │
│   └── keymaps.lua
│
├── langs/
│   ├── lua/
│   │   └── dap.lua
│   │
│   └── c_cpp/
│       └── dap.lua
│
└── plugins/
    └── 31-dap.lua
```

### Module responsibilities

| Module | Responsibility |
|---|---|
| `lua/config/dap/adapters.lua` | Central debugger adapter definitions |
| `lua/config/dap/setup.lua` | Shared DAP initialization, signs, UI, virtual text, listeners, and language configuration loading |
| `lua/langs/lua/dap.lua` | Lua debugging configurations using OSV |
| `lua/langs/c_cpp/dap.lua` | C and C++ launch configurations using LLDB |
| `lua/plugins/31-dap.lua` | DAP plugin declarations and shared setup initialization |
| `lua/config/keymaps.lua` | Centralized DAP keymaps |

### Shared DAP infrastructure

The shared setup owns:

- DAP initialization.
- Central adapter registration.
- Breakpoint and execution signs.
- Debugging highlight definitions.
- DAP UI layout and display configuration.
- Virtual-text configuration.
- Session lifecycle listeners.
- Language-specific DAP configuration loading.

Language modules define their own configurations without duplicating shared adapter registration.

### Adapter registration

The current adapter registry provides:

- `lldb` for native C and C++ debugging.
- `nlua` for Neovim Lua debugging through OSV.

Additional adapters should be registered centrally rather than independently duplicated across language modules.

### Centralized keymaps

DAP keymaps are maintained in `lua/config/keymaps.lua` under the `<leader>d` namespace.

The current mappings cover:

- Breakpoint toggling.
- Conditional breakpoints.
- Clearing breakpoints.
- Continue and run-to-cursor.
- Execution stepping.
- Pause and navigation.
- Last configuration.
- Disconnect and termination.
- DAP REPL.
- DAP UI.
- Variable inspection.
- Expression evaluation.

Keymap registration is centralized so that debugging workflows remain discoverable and consistent.

## Language Coverage

DAP support is evaluated against the established Stage 13 core baseline and additional integrations.

The following table distinguishes implemented integrations from remaining candidates.

| Language / Integration | Debugger / Adapter | Classification | Status |
|---|---|---|---|
| C | LLDB (`lldb-dap`) | Core | Implemented and validated |
| C++ | LLDB (`lldb-dap`) | Additional | Implemented and validated |
| Lua inside Neovim | OSV | Core | Implemented and validated |
| Lua standalone | EmmyLua DAP | Core | Planned |
| Rust | LLDB / CodeLLDB | Core | Planned |
| Python | `debugpy` | Core | Planned |
| JavaScript/TypeScript | `vscode-js-debug` | Core | Planned |
| PowerShell | PowerShell Editor Services | Core | Planned |
| Shell / Bash | Bash Debug | Core | Planned |
| Go | Delve | Additional | Planned |

This table identifies the intended debugger coverage. Planned integrations are not approved installations until their dependencies and implementation approach have been evaluated.

### Existing Lua debugging

OSV is used to debug Lua code running inside Neovim.

The current configurations support:

- Starting a debugging session for the current Neovim Lua workflow.
- Attaching to an existing Neovim debugging session using the configured host and port.

OSV is not a standalone Lua interpreter debugger. Standalone Lua debugging remains a separate integration requiring evaluation of an appropriate adapter.

### Existing C and C++ debugging

LLDB is used through `lldb-dap`.

The current launch configurations support:

- Selecting an existing executable.
- Using the current working directory.
- Stopping at program entry.
- Passing command-line arguments through the DAP configuration.
- Debugging C and C++ executables.

Compilation remains a separate workflow. The debugger expects a compiled executable with suitable debug symbols.

### Additional debugger evaluation

Remaining debugger integrations must be selected according to:

- External dependencies.
- Maintenance status.
- Platform compatibility.
- Runtime support.
- Adapter availability.
- Integration complexity.
- Debugging workflow requirements.

YAML, JSON, Markdown, TOML, HTML, CSS, Docker, SQL, and MDX do not automatically require dedicated DAP adapters.

Debugging support should be introduced only where an actual runtime or executable debugging requirement exists.

Future language candidates remain outside the current Stage 14 coverage. Their debugging requirements may be evaluated separately if they are admitted into the supported language baseline.

## Implemented Workflows

The current implementation provides the following debugging capabilities:

- Shared DAP initialization.
- Central adapter registration.
- Breakpoint management.
- Conditional breakpoints.
- Execution control and stepping.
- Debug REPL access.
- Variable inspection.
- Expression evaluation.
- Lua debugging through OSV.
- C debugging through LLDB.
- C++ debugging through LLDB.
- DAP UI initialization and cleanup.
- Centralized debugging keymaps.

The DAP UI opens during debugging initialization and closes when the debugging session terminates or exits, according to the configured lifecycle listeners.

## Validation Results

The current DAP implementation has passed all nine reported tests.

| Test | Result |
|---|---|
| DAP modules load successfully | PASS |
| LLDB adapter is detected | PASS |
| DAP UI opens and closes | PASS |
| DAP keymaps are registered | PASS |
| Breakpoints work | PASS |
| Lua OSV debugging works | PASS |
| C debugging works | PASS |
| C++ debugging works | PASS |
| DAP UI closes after termination | PASS |

**Validation result: 9/9 tests passed.**

These results establish successful validation of the current implementation in the tested environment.

They do not establish that all planned language integrations have been implemented, that all operating systems have been validated, or that Stage 14 is formally complete.

## Remaining Scope

The following work remains before Stage 14 can close.

### Language integrations

- Implement and validate Rust debugging through LLDB.
- Implement and validate Python debugging through `debugpy`.
- Implement JavaScript and TypeScript debugging through `vscode-js-debug`.
- Implement PowerShell debugging through PowerShell Editor Services.
- Implement optional Go debugging through Delve.
- Implement standalone Lua debugging through an appropriate EmmyLua DAP integration.
- Implement Bash debugging through Bash Debug.

### Dependency documentation

- Document each selected debugger and its external executable requirements.
- Document installation and verification procedures.
- Identify platform-specific debugger requirements.
- Document runtime and compiler compatibility.
- Keep debugger installation separate from Neovim plugin installation.

### Cross-platform validation

- Validate supported workflows on Windows.
- Validate supported workflows on Linux.
- Validate supported workflows on macOS.
- Document platform-specific limitations and unsupported combinations.

### Regression and acceptance

- Verify that existing DAP functionality remains intact as additional adapters are introduced.
- Verify that DAP changes do not regress LSP, completion, formatting, or language-pack workflows.
- Validate debugger launch and attach workflows where supported.
- Verify breakpoint, stepping, variable inspection, and termination behavior.
- Update DAP documentation and the project validation references.
- Complete the remaining formal acceptance requirements.

## Implementation Boundaries

The following boundaries preserve the architecture and prevent unrelated stages from being reopened:

- Keep DAP configuration separate from LSP configuration.
- Keep shared adapter registration centralized.
- Keep language-specific debugger configurations under `lua/langs/`.
- Do not assume that every supported language requires a debugger.
- Do not introduce Mason or silent debugger installation.
- Keep debugger executables separate from Neovim plugin installation.
- Avoid unnecessary modifications to existing language packs.
- Avoid introducing duplicate debugging interfaces.
- Keep user-facing debugging keymaps centralized in `lua/config/keymaps.lua`.
- Preserve the existing validated Lua, C, and C++ configurations.
- Do not replace working debugger integrations without evidence that a change is necessary.
- Plugin loading and adapter detection alone do not establish working debugging capabilities.
- Validate actual debugging behavior rather than relying exclusively on configuration or registration checks.
- Cross-platform support must be documented and tested rather than assumed.

## Completion Criteria

Stage 14 must satisfy the following requirements before formal closeout.

### Architecture and configuration

- [x] DAP architecture and ownership boundaries are established.
- [x] Required core DAP plugins are selected and integrated.
- [x] Shared DAP initialization is implemented.
- [x] Adapter registration is centralized.
- [x] Language-specific DAP configurations are modular.
- [x] DAP keymaps are centralized.
- [x] DAP UI and virtual-text configuration are implemented.

### Current debugger integrations

- [x] OSV integration is implemented for Neovim Lua debugging.
- [x] LLDB integration is implemented for C debugging.
- [x] LLDB integration is implemented for C++ debugging.
- [x] Breakpoint management is functional.
- [x] Debugging execution controls are implemented.
- [x] DAP UI lifecycle cleanup is implemented.
- [x] All nine reported DAP validation tests pass.

### Remaining integrations and acceptance

- [ ] Rust debugging is implemented and validated.
- [ ] Python debugging is implemented and validated.
- [ ] JavaScript and TypeScript debugging are implemented and validated.
- [ ] PowerShell debugging is implemented and validated.
- [ ] Go debugging is evaluated and implemented if retained in the accepted scope.
- [ ] Standalone Lua debugging is implemented and validated.
- [ ] Bash debugging is implemented and validated.
- [ ] External debugger dependencies and installation procedures are documented.
- [ ] Platform-specific requirements and limitations are documented.
- [ ] Windows debugging workflows are validated.
- [ ] Linux debugging workflows are validated.
- [ ] macOS debugging workflows are validated.
- [ ] Existing language workflows remain intact.
- [ ] Applicable syntax, smoke, regression, and interactive tests pass.
- [ ] DAP documentation and project references are complete.

## Stage Closeout

**Stage 14 remains in progress.**

The shared DAP architecture and the current Lua, C, and C++ debugging workflows are implemented and validated.

All nine reported DAP tests pass.

The remaining language integrations, dependency documentation, cross-platform validation, and formal acceptance requirements must be completed before the stage can be marked complete.

Further implementation should extend the existing validated architecture rather than replace it.

---

# Stage 15 — Development Workflows

<badge color="warning">Acceptance Pending</badge>

**Implementation status:** Configuration work complete.

## Objective

Extend the configuration with optional development workflows while preserving modular plugin ownership, explicit dependencies, and native Neovim integration.

This stage provides a dedicated location for development productivity integrations that complement the existing editing, LSP, completion, and formatting architecture.

## Selected Integration

| Plugin | Intended Role | Status |
|---|---|---|
| `codecompanion.nvim` | AI-assisted chat and inline editing | Configuration complete; acceptance pending |

### CodeCompanion

CodeCompanion provides AI-assisted development workflows through a local OpenAI-compatible server.

The integration must remain optional. It must not replace native editing, LSP, completion, or formatting capabilities.

## Scope

Stage 15 covers the following responsibilities:

- Configure CodeCompanion through its dedicated plugin module.
- Keep provider and adapter configuration explicit.
- Document local OpenAI-compatible server requirements.
- Keep credentials and sensitive configuration out of the repository.
- Define project-owned keymaps.
- Preserve existing language and editing workflows.
- Validate chat, inline editing, and provider connectivity.

## Implementation Boundaries

- Do not introduce another AI plugin without an explicit architectural decision.
- Do not make an external AI service mandatory for ordinary Neovim startup.
- Keep local server configuration separate from plugin configuration where appropriate.
- Avoid conflicts with existing keymap namespaces.
- Keep external services and executables separate from Neovim plugin installation.
- Successful plugin loading does not establish successful provider connectivity or working AI workflows.

## Completion Criteria

Stage 15 must satisfy the following requirements before formal closeout:

- [x] CodeCompanion configuration is implemented.
- [ ] CodeCompanion loads through the normal configuration startup path.
- [ ] Provider and adapter configuration is valid.
- [ ] The local OpenAI-compatible server is reachable.
- [ ] Chat workflows operate successfully.
- [ ] Inline editing workflows operate successfully.
- [ ] Project-owned mappings work without collisions.
- [ ] Existing LSP, completion, formatting, and editing workflows remain intact.
- [ ] External requirements and configuration instructions are documented.
- [ ] Applicable syntax, smoke, and interactive tests pass.

## Stage Closeout

Stage 15 remains open until all defined acceptance criteria are satisfied.

Configuration implementation is complete, but formal acceptance has not yet been granted.
