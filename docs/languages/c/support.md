# Stage 13: C Language Support

**Status: Complete**

## 1. Purpose

This document records the architecture, dependencies, implementation decisions, and validation results for C language support in the Neovim configuration.

C is one of the 13 core language groups in Stage 13. It uses Neovim's native Language Server Protocol (LSP) client and shares compatible infrastructure with the independently configured C++ language pack.

C++ is classified as an additional language integration, not a separate core language group. Its implementation remains independent while reusing shared C/C++ tooling and workflows.

The implementation follows these principles:

- **Native-first LSP:** Use Neovim's native `vim.lsp.config()` and `vim.lsp.enable()` APIs.
- **Explicit dependencies:** Do not use Mason or automatic external-tool installation.
- **Minimal integration:** Avoid unnecessary plugins and duplicate dependencies.
- **Manual formatting:** Do not introduce automatic format-on-save.
- **Project-aware compilation:** Use compilation databases where available.
- **Independent language packs:** Keep C and C++ configuration separate while sharing suitable infrastructure.
- **Explicit build workflows:** Provide deliberate CMake build and execution commands.
- **Centralized keymap ownership:** Register language-specific mappings through the existing keymap and autocmd infrastructure.

## 2. Architecture

### Directory structure

The C language pack is located at:

```text
lua/langs/c.lua
```

The C++ language pack is independently located at:

```text
lua/langs/cpp.lua
```

Shared clangd configuration is located at:

```text
lua/lsp/servers/clangd.lua
```

The shared CMake workflow is implemented in:

```text
lua/config/cmake.lua
```

Relevant configuration structure:

```text
lua/
├── config/
│   ├── cmake.lua
│   ├── format.lua
│   ├── keymaps.lua
│   ├── languages.lua
│   └── autocmds.lua
│
├── langs/
│   ├── c.lua
│   └── cpp.lua
│
├── lsp/
│   └── servers/
│       └── clangd.lua
│
└── plugins/
    ├── lsp.lua
    ├── treesitter.lua
    └── conform.lua
```

This is a focused view of the modules involved in C/C++ support, not a complete listing of the project.

Existing modules must be inspected before introducing additional files or responsibilities.

### Component responsibilities

| Component | Responsibility |
|---|---|
| `lua/langs/c.lua` | C-specific configuration and metadata |
| `lua/langs/cpp.lua` | C++-specific configuration and metadata |
| `lua/lsp/servers/clangd.lua` | Shared clangd configuration |
| `lua/config/cmake.lua` | CMake project discovery, build, and execution |
| `lua/config/keymaps.lua` | Centralized C/C++ and shared LSP mappings |
| `lua/config/autocmds.lua` | Buffer-local language mapping registration |
| Treesitter integration | Parser metadata, installation, and highlighting |
| Conform integration | `clang-format` formatting |
| Native Neovim LSP | Language-server configuration and lifecycle |
| WinLibs | GCC and G++ toolchain |
| Project build system | Compiler flags and compilation database |

C and C++ remain independently configured language packs. Shared infrastructure must not require both packs to be enabled.

## 3. Language Server

**Approved language server: `clangd`**

C uses `clangd` through Neovim's native LSP client. No additional LSP client plugin is required.

### Responsibilities

The clangd integration provides language intelligence, including:

- Code completion.
- Diagnostics.
- Go to definition and declaration.
- Find references.
- Hover documentation.
- Rename symbol.
- Document and workspace symbols.
- Code actions.
- Semantic analysis.
- Inlay hints.
- Source/header navigation.

### Native LSP ownership

The existing native LSP architecture owns:

- Server configuration and activation.
- Client attachment and lifecycle.
- LSP capabilities.
- Buffer-local LSP mappings.
- Diagnostics.
- Inlay hints.

The C language pack must not create another LSP client or duplicate shared server configuration.

### Server definition and activation

`nvim-lspconfig` supplies the clangd server definition. The shared integration uses Neovim's native LSP APIs to configure and activate the server.

The server definition must be available before the language pack activates clangd so that its capabilities and root markers are preserved.

The existing definition provides these project-root markers:

```lua
{
  ".clangd",
  ".clang-tidy",
  ".clang-format",
  "compile_commands.json",
  "compile_flags.txt",
  "configure.ac",
  ".git",
}
```

The shared configuration must preserve these defaults when applying project-specific or toolchain-specific settings.

### Executable

```text
clangd
```

The executable must be installed explicitly and available through the system `PATH`.

Mason must not install or manage clangd.

## 4. Compilation Database

**Primary compilation metadata: `compile_commands.json`**

A compilation database supplies clangd with the compilation context for individual source files.

Entries can describe:

- Compiler executable.
- Compiler arguments.
- Include directories.
- Preprocessor definitions.
- Language-standard flags.
- Target architecture.
- Other compilation options.

### Configuration policy

clangd should discover and use the project's compilation database whenever one is available.

The language packs must not hardcode project-specific compiler flags, include paths, or preprocessor definitions.

### Supported discovery mechanisms

| Mechanism | Purpose |
|---|---|
| `compile_commands.json` | Primary compilation database |
| `compile_flags.txt` | Simple-project fallback |
| `.clangd` | Project-specific clangd configuration |

These mechanisms serve different purposes. A compilation database provides per-file compiler invocations, while `compile_flags.txt` provides a simpler shared set of flags.

### CMake integration

CMake can generate a compilation database:

```powershell
cmake -S . -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
```

The generated file is normally located at:

```text
build/compile_commands.json
```

clangd must be able to locate the database in the appropriate build directory. If it is not discoverable from the source tree, the project must configure the appropriate discovery mechanism.

### Bear integration

Bear can generate a compilation database by intercepting compatible build-system compiler invocations.

Example:

```powershell
bear -- make
```

Bear is optional and is not a mandatory C development dependency.

### Fallback policy

When no compilation database is available, clangd may use its fallback configuration.

Fallback behavior must remain conservative. It does not replace accurate project compilation metadata.

## 5. Compiler and Toolchain

**Approved compiler: GCC from WinLibs**

C reuses the existing WinLibs GCC/MinGW-w64 POSIX UCRT x64 toolchain.

### Tool inventory

| Tool | Executable | Purpose |
|---|---|---|
| GCC | `gcc.exe` | C compilation |
| G++ | `g++.exe` | C++ compilation |
| GNU Binutils | `ar.exe` | Static library archiving |
| GNU Binutils | `ld.exe` | Linking |
| GNU Binutils | `objdump.exe` | Object-file inspection |

The actual executable inventory must be verified against the installed WinLibs distribution.

### Toolchain policy

- Reuse the existing WinLibs installation.
- Do not introduce another default C compiler.
- Do not install MSVC as part of the baseline.
- Do not install a separate compiler solely for clangd.
- Keep compilation independent of the language-server implementation.
- Share the toolchain between C and C++.

clangd provides language intelligence. GCC and G++ perform compilation.

## 6. Treesitter

**Approved parsers: `c` and `cpp`**

The C language pack contributes this parser metadata:

```lua
parser_by_filetype = {
  c = "c",
}
```

The C++ language pack independently contributes:

```lua
parser_by_filetype = {
  cpp = "cpp",
}
```

The central Treesitter configuration owns parser discovery, installation, and highlighting setup.

When an enabled language pack declares a parser, the central integration handles its installation lifecycle.

The language packs must not create separate Treesitter instances or implement their own parser installation mechanisms.

## 7. Formatting

**Approved formatter: `clang-format`**

Formatting is integrated through the existing Conform configuration.

| Property | Decision |
|---|---|
| Formatter | `clang-format` |
| Integration | Conform |
| Command | `:Format` |
| Keymap | `<leader>cf` |
| Format on save | Disabled |
| LSP formatting fallback | Disabled |

Formatting is manually triggered.

The formatter must respect project-level configuration when available:

```text
.clang-format
```

clangd provides language intelligence; clang-format provides source formatting. These responsibilities remain separate.

C and C++ share the same formatter executable and configuration mechanism.

## 8. Static Analysis

**Approved analysis tool: `clang-tidy`**

clang-tidy provides additional static analysis for C and C++ projects.

It can identify:

- Potential programming errors.
- Suspicious code patterns.
- Maintainability issues.
- Performance concerns.
- Modernization opportunities.

### Integration policy

clang-tidy may be integrated through clangd's supported configuration.

The project does not introduce `nvim-lint` solely for C analysis.

Project-specific analysis rules belong in:

```text
.clang-tidy
```

Static-analysis checks should use the project's compilation context.

clang-tidy is an approved optional component. Its installation and activation remain explicit.

## 9. Filetypes and Headers

The C language pack owns C-specific filetype configuration.

| Extension | Expected filetype |
|---|---|
| `.c` | `c` |
| `.h` | Project-dependent C or C++ classification |

Header files require special attention because `.h` can represent either C or C++ headers.

The implementation must not blindly force every `.h` file into C mode.

clangd should use project metadata and header-inference mechanisms where appropriate.

The C++ language pack owns its C++ source and header filetypes, including `.cpp`, `.cc`, `.cxx`, `.hpp`, `.hh`, and `.hxx`, as supported by the existing configuration.

C++ header handling must remain compatible with the C pack.

## 10. Source and Header Navigation

The C/C++ workflow supports navigation between source and header files through clangd's source/header switching extension.

Example relationships:

```text
main.c
main.h
```

```text
main.cpp
main.hpp
```

The implemented mapping is:

```text
<leader>ch
```

### Implementation

The mapping is registered through the centralized keymap module.

The implementation:

1. Locates the clangd client attached to the current buffer.
2. Checks support for the source/header switching method.
3. Sends the `textDocument/switchSourceHeader` request.
4. Handles rejected requests and callback errors.
5. Handles cases where no matching file is returned.
6. Opens the returned file in the original window.
7. Avoids switching if the original buffer or window is no longer valid.

The mapping is buffer-local and registered for C and C++ buffers through the existing FileType autocmd infrastructure.

No additional navigation plugin is required.

## 11. CMake Build and Execution

**Implemented integration: `lua/config/cmake.lua`**

CMake provides a shared build and execution workflow for C and C++ projects.

The integration is independent of the individual language packs and uses the existing project structure rather than introducing a separate project-root module.

### Project discovery

The module locates the outermost ancestor containing:

```text
CMakeLists.txt
```

It uses the current file buffer to identify the project.

It rejects invalid buffers, unnamed buffers, and buffers without a valid file path.

### Build workflow

The implemented command is:

```vim
:CMakeBuild
```

The C/C++ buffer-local mapping is:

```text
<leader>cb
```

The command:

1. Resolves the project root from the current buffer.
2. Checks for the project's `build/` directory.
3. Constructs the CMake build command.
4. Runs the process with the project root as its working directory.
5. Captures standard output and standard error.
6. Parses supported compiler diagnostics into quickfix entries.
7. Reports build success or failure.

The build command is equivalent to:

```powershell
cmake --build build
```

The integration does not configure projects automatically.

If the build directory does not exist, the user must configure the project explicitly:

```powershell
cmake -S . -B build
```

### Execution workflow

The implemented command is:

```vim
:CMakeRun
```

The C/C++ buffer-local mapping is:

```text
<leader>cr
```

The command:

1. Resolves the project root.
2. Prompts for an executable path.
3. Accepts project-relative or absolute paths.
4. Rejects directories and non-executable files.
5. Opens a bottom terminal split.
6. Executes the program with the project root as its working directory.
7. Cleans up the terminal window and buffer if process startup fails.

The executable is selected explicitly by the user.

The integration does not guess the target executable or automatically run the most recently built target.

### Command initialization

The CMake module defines `M.setup()`. Defining this function does not register commands until it is called.

The root `init.lua` initializes the module directly:

```lua
require("config.cmake").setup()
```

This call is made once during startup alongside the other general configuration modules.

The commands are therefore available after initialization, independently of whether a C or C++ buffer is currently open.

### Build-system scope

CMake is the approved initial build integration.

Make and Meson are deferred.

The CMake integration does not replace project build configuration, compiler flags, or compilation-database management.

## 12. Compilation Database Management

The following command has been proposed:

```vim
:CCompileDb
```

Its purpose would be to help locate or select a compilation database when automatic discovery is insufficient.

This command is **proposed only**. It is not implemented or approved as part of the baseline.

If retained, it must:

- Reuse existing project-root infrastructure.
- Avoid automatic database generation.
- Avoid installing build tools.
- Avoid modifying compiler flags.
- Avoid silently overriding valid project metadata.
- Require explicit user action when selecting a database.

A new root-management module must not be introduced solely to support this proposal.

## 13. External Tool Inventory

| Tool | Category | Status |
|---|---|---|
| WinLibs GCC | Compiler | Approved and installed |
| WinLibs G++ | Compiler | Approved and installed |
| clangd | Language server | Approved and installed |
| clang-format | Formatter | Approved and installed |
| clang-tidy | Static analysis | Approved and installed |
| CMake | Build integration | Supported and installed |
| Ninja | Build generator | Verified in real-project validation |
| Bear | Compilation database generation | Optional |

External tools are managed through the existing modular Windows installation infrastructure.

The C installation script installs or validates only the dependencies it owns. Shared dependencies must not be installed repeatedly by the C and C++ integrations.

Shared tool ownership includes:

- GCC and G++ through the WinLibs toolchain.
- clangd for both languages.
- clang-format for both languages.
- clang-tidy for both languages.
- CMake and Ninja where required by the selected build workflow.

No Mason installation or automatic startup installation is permitted.

## 14. Configuration Ownership

| Responsibility | Owner |
|---|---|
| C filetypes | C language pack |
| C++ filetypes | C++ language pack |
| C parser metadata | C language pack and central Treesitter configuration |
| C++ parser metadata | C++ language pack and central Treesitter configuration |
| Language-server association | Shared clangd configuration |
| LSP client lifecycle | Native Neovim LSP |
| LSP keymaps | Centralized LSP keymap infrastructure |
| C/C++ workflow keymaps | Centralized keymap module |
| FileType mapping registration | `config.autocmds` |
| CMake commands | `config.cmake` |
| CMake initialization | Root `init.lua` |
| Formatting | Conform |
| Formatting rules | `.clang-format` |
| Static-analysis rules | `.clang-tidy` |
| Compiler configuration | Project build system |
| Compilation database | Project build system |
| External dependencies | Modular installation scripts |

This separation prevents duplicate configuration and supports independent language-pack activation.

## 15. Validation Results

Validation distinguishes executable availability, configuration correctness, automated tests, and actual editor behavior. Passing one category does not automatically establish the others.

### 15.1 External tools

Verified versions:

| Tool | Verified version |
|---|---|
| GCC | 16.2.0 |
| G++ | 16.2.0 |
| clangd | 23.1.5 |
| clang-format | 23.1.5 |
| clang-tidy | 23.1.5 |
| CMake | 4.4.4 |
| Ninja | 1.13.2 |

The WinLibs compiler is the MinGW-w64 POSIX UCRT x64 toolchain.

The installed LLVM clang executable targets MSVC. It must not be confused with the WinLibs GCC toolchain.

### 15.2 clangd and native LSP

The following C language-server checks passed:

- [x] clangd executable discovery.
- [x] C-only filetype configuration.
- [x] GCC compiler query-driver configuration.
- [x] Native Neovim LSP attachment.
- [x] C diagnostics.
- [x] Go to definition.
- [x] Find references.
- [x] Hover documentation.
- [x] Completion request.
- [x] Signature help.
- [x] Rename symbol.
- [x] Document symbols.

The find-references and rename tests accounted for Windows short-path and long-path aliases when comparing returned locations.

**Workspace symbols:** The initial headless test returned an empty result because the test did not load the `nvim-lspconfig` server definition before activating the language pack.

The installed definition and merged configuration were subsequently inspected. The required root markers, including `compile_commands.json`, were present after loading the definition.

The initial result is therefore recorded as a test-initialization issue, not evidence of a missing clangd configuration capability.

The workspace-symbol workflow remains a non-blocking follow-up test and is not represented as a passed behavioral test.

### 15.3 Compilation database

The following checks passed:

- [x] Created a temporary `compile_commands.json`.
- [x] clangd loaded the compilation database.
- [x] clangd executed GCC through the configured query driver.
- [x] MinGW-w64 system include directories were discovered.
- [x] clangd recognized the MinGW target.
- [x] Project include-directory behavior was covered by compilation-context validation.
- [x] Project compiler configuration remained owned by the build system.
- [x] Compilation database discovery was supported through the configured clangd integration.

The project remains responsible for supplying accurate compilation metadata. The language pack does not generate or rewrite project compiler flags.

### 15.4 Treesitter

C and C++ parser metadata are part of the completed language-pack implementation.

The central Treesitter configuration owns parser installation and setup.

No separate Treesitter instance or language-pack-specific installation mechanism is introduced.

### 15.5 Formatting

The approved formatting integration is:

- Formatter: `clang-format`.
- Integration: Conform.
- Command: `:Format`.
- Keymap: `<leader>cf`.
- Format on save: disabled.
- LSP formatting fallback: disabled.

The formatter executable and shared C/C++ integration are part of the approved implementation.

Project formatting rules remain in `.clang-format`.

### 15.6 Static analysis

clang-tidy is the approved C/C++ static-analysis executable.

Its configuration is project-specific and belongs in `.clang-tidy`.

The architecture does not introduce `nvim-lint` solely for C analysis.

### 15.7 Header behavior

The C and C++ language packs retain separate filetype ownership.

The implementation avoids forcing every `.h` file into C mode.

clangd uses project metadata and header-inference mechanisms where appropriate.

### 15.8 CMake build and execution

Automated CMake tests:

- [x] Outermost CMake project-root detection.
- [x] Invalid and unnamed buffer handling.
- [x] Build command construction.
- [x] Build-directory validation.
- [x] Build process execution.
- [x] Build process failure reporting.
- [x] Build output parsing.
- [x] Executable prompt cancellation.
- [x] Empty executable input handling.
- [x] Executable path resolution.
- [x] Directory and missing executable rejection.
- [x] Terminal startup failure cleanup.

Real Windows project validation:

- [x] CMake 4.4.4 detected.
- [x] Ninja 1.13.2 detected.
- [x] WinLibs GCC/G++ 16.2.0 detected.
- [x] CMake project configured.
- [x] Build executed successfully through `<leader>cb`.
- [x] Executable launched successfully through `<leader>cr`.
- [x] Executable output confirmed: `CMake + Ninja + WinLibs: OK`.

The real-project test confirms that the CMake build and execution mappings work through the running Neovim configuration.

### 15.9 C/C++ keymaps and source/header navigation

Automated checks:

- [x] C/C++ build mapping registered buffer-locally.
- [x] C/C++ run mapping registered buffer-locally.
- [x] C/C++ source/header mapping registered buffer-locally.
- [x] C/C++ mappings are not registered globally.
- [x] Rust mappings remain buffer-local.
- [x] C/C++ and Rust mappings remain isolated.
- [x] Existing global Format mapping remains available.
- [x] C FileType registers C/C++ mappings.
- [x] C++ FileType registers C/C++ mappings.
- [x] Unrelated filetypes do not receive C/C++ mappings.
- [x] clangd source/header request uses the expected extension method.
- [x] Request and callback errors are handled.
- [x] Missing matching files are handled.
- [x] Successful switching opens the returned file in the original window.

Real-project validation:

- [x] `<leader>ch` switches from source to header.
- [x] `<leader>ch` switches from header to source.

### 15.10 Automated quality checks

The seven C/C++ and CMake test suites passed:

| Test suite | Checks passed |
|---|---:|
| C/C++ keymaps | 7 |
| C/C++ autocmds | 7 |
| clangd source/header switching | 15 |
| CMake project roots | 4 |
| CMake build command | 3 |
| CMake build execution | 6 |
| CMake executable execution | 7 |
| **Total** | **49** |

Additional checks:

- [x] Lua syntax validation: 64 Lua files passed.
- [x] Targeted StyLua validation for the C/C++ implementation and selected tests.
- [x] `git diff --check` completed cleanly.

**Repository-wide formatting qualification:** `stylua --check .` reported existing formatting differences in unrelated configuration, plugin, Rust test, and other test files. These files were not broadly reformatted as part of the C/C++ integration.

The CMake executable test file also had an outstanding formatting difference and was excluded from the targeted StyLua command.

The repository-wide formatting differences are not represented as a successful repository-wide StyLua check. They remain a separate repository-maintenance task.

## 16. Scope Exclusions

The Stage 13 C language integration does not introduce:

- MSVC toolchain installation.
- Mason package management.
- A separate C LSP client.
- A separate Treesitter plugin.
- Automatic format-on-save.
- Automatic LSP formatting fallback.
- `nvim-lint` integration.
- Automatic compilation database generation.
- Automatic build execution.
- Dedicated C debugging infrastructure within Stage 13.
- Dedicated C testing frameworks.
- Objective-C support.
- CUDA support.

CMake integration provides explicit build and execution commands. It does not automatically configure, build, or execute projects.

C and C++ debugging is handled by the shared Stage 14 DAP infrastructure. It is not duplicated inside the Stage 13 language packs.

These exclusions keep Stage 13 focused on language support.

## 17. Relationship with C++ Support

C and C++ are independently configured language packs that share appropriate infrastructure.

C is a core Stage 13 language group. C++ is an additional Stage 13 language integration.

Both language packs are implemented.

| Component | C | C++ |
|---|---|---|
| Stage 13 classification | Core language group | Additional integration |
| Language pack | `c.lua` | `cpp.lua` |
| Language server | clangd | clangd |
| LSP client | Native Neovim | Native Neovim |
| Treesitter parser | `c` | `cpp` |
| Formatter | clang-format | clang-format |
| Static analysis | clang-tidy | clang-tidy |
| Compiler | GCC | G++ |
| Toolchain | WinLibs | WinLibs |
| Compilation database | `compile_commands.json` | `compile_commands.json` |
| Build integration | Shared CMake module | Shared CMake module |
| Build mapping | `<leader>cb` | `<leader>cb` |
| Run mapping | `<leader>cr` | `<leader>cr` |
| Source/header mapping | `<leader>ch` | `<leader>ch` |

### Shared infrastructure principles

1. C and C++ retain separate language packs.
2. clangd is configured once and shared.
3. clang-format and clang-tidy are shared executables.
4. GCC and G++ belong to the same WinLibs toolchain.
5. Each language owns its filetypes and parser metadata.
6. Each language pack activates only its own filetypes.
7. Project compilation databases determine compiler flags and include paths.
8. Shared configuration must not assume that both languages are enabled.
9. Shared dependencies must not be installed twice.
10. C++ support must not regress existing C functionality.
11. CMake build and execution workflows are shared rather than duplicated.
12. C/C++ workflow mappings remain buffer-local.

## 18. Completion Criteria

<badge color="success">Stage 13 Complete</badge>

C support is implemented as part of the completed Stage 13 language-support workstream.

The C/C++ implementation passed its reported automated tests and real-project workflow validation.

### Completed implementation and validation

- [x] C language pack implemented as a core language group.
- [x] C++ language pack implemented as an additional integration.
- [x] clangd integrated through native Neovim LSP.
- [x] Shared clangd configuration supports independent C and C++ activation.
- [x] WinLibs GCC verified.
- [x] WinLibs G++ verified.
- [x] clangd verified.
- [x] clang-format verified as an installed executable.
- [x] clang-tidy verified as an installed executable.
- [x] CMake build and execution integration implemented.
- [x] CMake initialization registered in root `init.lua`.
- [x] C/C++ buffer-local keymaps implemented.
- [x] Automated C/C++ and CMake tests passed: 49/49.
- [x] Real CMake build passed.
- [x] Real CMake executable execution passed.
- [x] Real clangd source/header switching passed.
- [x] Lua syntax validation passed.
- [x] Targeted StyLua validation passed.
- [x] `git diff --check` passed.
- [x] C/C++ integration accepted within the completed Stage 13 language-support workstream.

### Non-blocking follow-up maintenance

The following items are retained as additional verification or maintenance tasks. They do not reopen Stage 13:

- [ ] Rerun the end-to-end workspace-symbol test with the corrected server initialization order.
- [ ] Perform additional project-specific compilation database checks as required.
- [ ] Perform additional Treesitter parser checks if the central parser configuration changes.
- [ ] Perform additional Conform formatting checks if the formatter configuration changes.
- [ ] Perform additional clang-tidy checks against projects with their own `.clang-tidy` rules.
- [ ] Reconcile repository-wide StyLua differences outside the C/C++ implementation.
- [ ] Review installation scripts when shared dependency ownership changes.

These follow-ups must not be represented as failed Stage 13 acceptance criteria. They remain separate maintenance tasks unless a regression is discovered.

## 19. Final Architecture Decision

C support uses a native-first, project-aware development architecture.

Approved baseline:

- **Language server:** clangd.
- **LSP client:** Native Neovim.
- **Parser:** Treesitter C.
- **Formatter:** clang-format through Conform.
- **Static analysis:** clang-tidy.
- **Compiler:** GCC from WinLibs.
- **Compilation metadata:** `compile_commands.json`.
- **Build integration:** CMake.
- **Build and execution commands:** `:CMakeBuild` and `:CMakeRun`.
- **Source/header navigation:** clangd extension through `<leader>ch`.
- **Installation:** Explicit Windows dependency provisioning.

C remains an independent core language pack while reusing shared C/C++ infrastructure.

C++ remains an independently configured additional integration.

The project defines how its code is compiled. The language packs provide language-specific integration without embedding project build assumptions.

**Guiding principle:**

> Keep language configuration independent. Share infrastructure where it makes architectural sense. Let the project define how its code is compiled.
