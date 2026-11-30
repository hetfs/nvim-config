# Rust Support

**Stage:** 13 – Language Packs
**Pack:** `rust`
**Tier:** Core
**Status:** Implementation complete; validation passed; Stage 13 accepted

This document records the architecture, implementation, and validation of Rust support in `nvim-config`.

The Rust integration supports standalone Cargo crates and Cargo workspaces. It uses `rust-analyzer` for language intelligence, `rustfmt` through Conform for formatting, the existing Tree-sitter integration for syntax support, and a native `:Cargo` command for common Cargo workflows.

This document covers the Neovim-side integration. It does not replace the separate Rust installation guide, which owns Rustup, the compiler toolchain, linker configuration, the Windows SDK, and operating-system prerequisites.

The implementation follows the project's native-first architecture. It reuses Neovim's built-in LSP client, the existing language registry, Conform, Tree-sitter, terminal buffers, and centralized keymaps. It introduces no Rust-specific plugin dependency and does not install external tools during Neovim startup.

## 1. Goals and design principles

- **Native-first:** Use `vim.lsp.config()`, `vim.lsp.enable()`, native filetype detection, Tree-sitter, and Neovim terminal facilities.
- **Language intelligence:** Use `rust-analyzer` for completion, hover, navigation, references, rename, code actions, and diagnostics.
- **External formatting:** Use `rustfmt` through the existing Conform integration.
- **Manual formatting:** Preserve the existing `:Format` workflow. Format-on-save remains disabled by default.
- **Single formatting authority:** Conform owns Rust formatting. Rust-analyzer formatting capabilities are disabled for Rust buffers.
- **Optional Clippy:** Allow rust-analyzer to run Clippy when the optional component is installed and configured.
- **Workspace awareness:** Resolve Cargo workspace roots so workspace members share the appropriate rust-analyzer project root.
- **Cross-platform design:** Support Windows, Linux, and macOS without constructing shell-specific command strings.
- **Shared ownership:** Reuse the existing language registry, formatter resolver, LSP lifecycle, Tree-sitter setup, and centralized keymaps.
- **Testability:** Keep root resolution and configuration behavior independently testable.
- **Explicit dependencies:** Detect missing external tools and report actionable diagnostics. Never install tools during startup.

## 2. Scope

### Included

- `rust-analyzer` configuration and activation through Neovim's native LSP API.
- Rust filetype and Tree-sitter parser support.
- `rustfmt` formatting through Conform.
- Cargo workspace and standalone crate root resolution.
- A native `:Cargo` command for common Cargo workflows.
- Optional Clippy integration through rust-analyzer.
- Offline configuration tests and real-toolchain integration tests.

### Deferred or excluded

- Rust toolchain installation and operating-system prerequisites.
- CodeLLDB and DAP configuration, which belong to Stage 14.
- A Rust-specific plugin.
- Automatic tool installation or updates.
- A second TOML parser or formatter.
- Native inlay-hint configuration.
- Experimental rust-analyzer extension commands.
- Full Cargo manifest parsing in Lua.

## 3. Component inventory

| Concern | Component | Ownership |
|---|---|---|
| Compiler | `rustc` | External Rust toolchain |
| Build and package manager | `cargo` | External Rust toolchain |
| Language server | `rust-analyzer` | External tool |
| LSP server definition | `nvim-lspconfig` | Existing plugin; definitions only |
| LSP configuration and activation | `vim.lsp.config()`, `vim.lsp.enable()` | Neovim native |
| Formatter | `rustfmt` | External Rust toolchain |
| Formatter integration | Conform | Existing plugin |
| Rust parser | `rust` | Existing Tree-sitter infrastructure |
| Cargo manifest support | Existing TOML support | Data-language pack |
| Optional linter | Clippy through rust-analyzer | Optional external component |
| Build and test terminal | Neovim terminal and job APIs | Neovim native |
| Debugging | CodeLLDB and DAP | Stage 14 |

`Cargo.toml` and `Cargo.lock` are TOML files. The existing data-language pack owns TOML parsing and formatting. Rust support must not introduce a competing TOML parser or formatter.

## 4. Architecture and file ownership

The Rust pack is implemented in:

```text
lua/
├── langs/
│   ├── init.lua
│   └── rust.lua
└── config/
    ├── autocmds.lua
    ├── format.lua
    ├── keymaps.lua
    ├── lsp.lua
    └── rust.lua
```

The Rust-specific validation scripts are:

```text
scripts/
├── test-rust-clippy.lua
├── test-rust-edition.lua
├── test-rust-lsp.lua
├── test-rust-parser.lua
└── test-rust-roots.lua
```

The architecture assigns responsibilities as follows:

| Component | Responsibility |
|---|---|
| `lua/langs/rust.lua` | Rust pack metadata, Cargo root resolution, rust-analyzer configuration, and Rust-specific LSP behavior |
| `lua/langs/init.lua` | Discovers root-level language packs and initializes them through the shared registry |
| `lua/config/format.lua` | Existing Conform configuration and Rust formatter integration |
| `lua/config/autocmds.lua` | Rust buffer-local settings and Rust keymap registration |
| `lua/config/rust.lua` | Native `:Cargo` command |
| `lua/config/lsp.lua` | Shared LSP configuration and attachment behavior |
| `lua/config/keymaps.lua` | Centralized shared and Rust-specific keymaps |
| `lua/plugins/treesitter.lua` | Existing parser registration, installation, and highlighting lifecycle |
| `scripts/test-rust-*.lua` | Focused Rust configuration and integration tests |

The language registry automatically discovers and initializes root-level language packs. Rust does not require a separate pack-enablement setting or an additional activation mechanism.

Do not create a second language registry, plugin-loading path, or formatter lifecycle for Rust.

### 4.1 Preserve shared behavior

Rust configuration preserves the existing shared LSP and formatting architecture:

- Shared `LspAttach` handling continues to register the common LSP keymaps.
- Centralized diagnostics and LSP keymaps remain unchanged.
- The language registry retains its existing discovery and metadata contracts.
- Conform retains its existing formatter resolver and precedence rules.
- Format-on-save remains disabled by default.
- LSP formatting fallback remains disabled by default.

Rust-specific behavior must extend these shared facilities rather than replace or duplicate them.

## 5. External tool requirements

The Rust pack expects its external tools to be installed and available in the environment from which Neovim is launched.

| Executable or component | Requirement | Purpose |
|---|---|---|
| `rust-analyzer` | Required | Language server |
| `rustfmt` | Required | Formatting |
| `cargo` | Required | Build, check, test, run, and package workflows |
| `rustc` | Required through the Rust toolchain | Compilation |
| `rust-src` | Recommended | Standard-library source navigation |
| Clippy | Optional | Additional diagnostics |

The separate Rust installation guide owns tool provisioning and operating-system-specific setup.

The Neovim integration may check executable availability and report missing requirements. It must not invoke `rustup component add`, download binaries, modify PATH, or install prerequisites automatically.

### 5.1 Validation categories

Keep the following validation categories distinct:

- **Configuration validation:** Checks Lua configuration and helper behavior without launching Rust tools.
- **Toolchain validation:** Checks that required executables are discoverable.
- **Integration validation:** Launches rust-analyzer, rustfmt, and Cargo against real projects.

Offline configuration tests must not fail solely because an external executable is unavailable. Tests that require external tools must identify themselves as integration tests.

## 6. Rust language-pack implementation

### 6.1 Pack metadata and discovery

Rust is implemented as the root-level language pack `lua/langs/rust.lua`.

The pack contributes:

- Formatter metadata for `rustfmt`.
- Parser metadata mapping the `rust` filetype to the `rust` Tree-sitter parser.
- Rust-specific LSP configuration and behavior.

The shared registry discovers the pack and invokes its setup lifecycle. Rust must use the registry's existing metadata contract; it must not introduce fields that the registry does not consume.

There is no separate Rust activation setting. Do not document or test a `packs.rust` configuration switch.

### 6.2 Cargo project-root detection

The root resolver supports:

1. Standalone crates containing `Cargo.toml`.
2. Member crates inside Cargo workspaces.
3. Projects described by `rust-project.json`.
4. Rust files outside recognized Cargo or rust-analyzer projects.

For Cargo projects, workspace resolution delegates to Cargo:

```text
cargo locate-project --workspace --message-format plain --manifest-path <manifest>
```

This avoids reproducing Cargo's manifest and workspace semantics in Lua.

The resolver:

1. Finds the nearest applicable `Cargo.toml` or `rust-project.json`.
2. Uses the directory containing `rust-project.json` when that marker identifies the applicable project root.
3. Uses `cargo locate-project --workspace` to resolve the Cargo workspace manifest.
4. Normalizes the resulting path.
5. Falls back to the nearest Cargo manifest directory when Cargo cannot perform the lookup.

The LSP root callback uses asynchronous process execution for Cargo root resolution. Before applying the result, it verifies that the buffer remains valid and that its path has not changed.

The synchronous root helper is reserved for explicit workflows and tests. It is not the normal LSP startup path.

Cargo remains authoritative for workspace membership, exclusions, and manifest semantics. The resolver does not implement a general TOML parser.

### 6.3 Edition resolution and formatting

Conform owns Rust formatting through `rustfmt`.

The formatter configuration supplies a fallback edition:

```lua
rustfmt = {
    options = {
        default_edition = "2024",
    },
},
```

The formatter uses the project edition when it can resolve it from the Cargo project configuration. Otherwise, it uses the configured fallback edition.

Edition validation covers:

- Explicit package edition handling.
- Workspace-inherited edition handling.
- The configured fallback when no project edition is available.
- The final `rustfmt` argument list.

The workspace-inherited edition validation passed. An earlier exploratory assertion incorrectly expected the fallback edition for the workspace fixture. The observed formatter arguments contained the expected inherited workspace edition, and the test expectation was corrected.

Cargo remains authoritative for package and workspace edition semantics. Do not introduce a custom TOML parser solely to reproduce those rules.

The formatter preserves Conform's stdin/stdout behavior. It must not independently rewrite the source file.

The existing formatting policies remain unchanged:

- `:Format` is the manual formatting entry point.
- `<leader>cf` remains governed by centralized keymaps.
- Format-on-save remains disabled by default.
- LSP formatting fallback remains disabled by default.

### 6.4 rust-analyzer configuration

Configure and enable rust-analyzer through Neovim's native LSP API:

```lua
vim.lsp.config("rust_analyzer", {
    -- Rust-specific settings and callbacks.
})

vim.lsp.enable("rust_analyzer")
```

`nvim-lspconfig` supplies the server definition. Neovim's native API remains responsible for configuration and activation.

Do not use the legacy interface:

```lua
require("lspconfig").rust_analyzer.setup({})
```

The Rust configuration:

- Uses the Rust Cargo root resolver.
- Enables Cargo build-script support.
- Enables procedural macro support.
- Keeps `cargo.allFeatures` disabled.
- Uses `check.command = "check"` by default.
- Uses `check.command = "clippy"` when optional Clippy integration is enabled and the executable is available.
- Preserves the shared LSP attachment lifecycle.

The relevant settings include:

```lua
cargo = {
    allFeatures = false,
    buildScripts = {
        enable = true,
    },
},
procMacro = {
    enable = true,
},
check = {
    command = check_command,
},
```

Do not enable `cargo.targetDir = true` by default. A separate target directory duplicates build artifacts and consumes additional disk space. Consider it only if a reproducible build-contention problem justifies the trade-off.

### 6.5 Rust-specific LSP attachment behavior

The Rust module uses a dedicated `LspAttach` autocmd group.

When rust-analyzer attaches, the Rust-specific callback disables:

- `documentFormattingProvider`
- `documentRangeFormattingProvider`

This leaves Conform as the only Rust formatting authority.

The Rust-specific callback must not replace the shared LSP attachment callback or duplicate common keymaps and diagnostics behavior.

### 6.6 Rust buffer settings

Neovim's built-in `.rs` filetype detection is used. No additional filetype detector is required.

The existing autocmd configuration applies these Rust buffer-local defaults:

```lua
vim.opt_local.shiftwidth = 4
vim.opt_local.tabstop = 4
vim.opt_local.softtabstop = 4
vim.opt_local.expandtab = true

vim.opt_local.foldmethod = "expr"
vim.opt_local.foldexpr = "v:lua.vim.treesitter.foldexpr()"
```

These are editor defaults. `rustfmt` owns formatted output.

The Rust `FileType` callback also registers the Rust-specific buffer-local keymaps through the centralized keymap module.

Do not add a custom `commentstring` unless native commenting is demonstrated to be incorrect for Rust.

### 6.7 Native Cargo command

The project provides a native `:Cargo` command through `lua/config/rust.lua`.

Examples:

```vim
:Cargo build
:Cargo check
:Cargo test
:Cargo run -- --verbose
:Cargo clippy --all-targets
:Cargo fmt
```

The command:

- Resolves the Cargo project root.
- Checks that Cargo is executable.
- Passes arguments as a list rather than a shell-concatenated string.
- Opens a dedicated terminal split.
- Sets the terminal working directory to the resolved project root.
- Preserves terminal output after the process exits.
- Reports failures to start the terminal job.

The command is a convenience wrapper, not a replacement for Cargo.

Completed terminal buffers are intentionally preserved so command output remains available. Do not claim that a generalized terminal lifecycle or additional exit-status UI is implemented unless it is added separately.

Macro expansion, Cargo manifest navigation, and external documentation commands are excluded from the initial implementation. These depend on rust-analyzer extension methods rather than standard LSP requests.

### 6.8 Centralized keymaps

Rust keymaps are defined in `lua/config/keymaps.lua` through the Rust-specific `M.rust(bufnr)` function.

They are registered as buffer-local normal-mode mappings when the Rust `FileType` autocmd runs. They are not global mappings and do not appear in non-Rust buffers.

| Mode | Key | Command | Description |
|---|---|---|---|
| Normal | `<leader>cr` | `:Cargo run` | Rust: Run project |
| Normal | `<leader>cb` | `:Cargo build` | Rust: Build project |
| Normal | `<leader>ct` | `:Cargo test` | Rust: Run tests |
| Normal | `<leader>cc` | `:Cargo check` | Rust: Check project |

The mappings dispatch to the native `:Cargo` command. They do not execute Cargo directly or duplicate its root-resolution and terminal logic.

The Rust mappings use the existing `<leader>c` namespace without overriding shared workflows:

- `<leader>cd` remains the diagnostics workflow.
- `<leader>cq` remains the diagnostics quickfix workflow.
- `<leader>cf` remains the manual formatting workflow.
- `<leader>ca` remains the code-action workflow.
- `<leader>ck` remains the signature-help workflow.

Do not define Rust keymaps inside `lua/langs/rust.lua` or `lua/config/rust.lua`.

## 7. Optional features and formatting policy

| Feature | Default | Status |
|---|---:|---|
| Clippy diagnostics | Disabled | Implemented as an opt-in rust-analyzer check command |
| Native inlay hints | Disabled | Deferred; not implemented |
| Format-on-save | Disabled | Governed by global formatting policy |
| LSP formatting fallback | Disabled | Conform remains authoritative |
| All Cargo features | Disabled | Configured off |
| Separate rust-analyzer target directory | Disabled | Deferred |

### 7.1 Clippy

Clippy is optional. When enabled and available, rust-analyzer uses:

```lua
check = {
    command = "clippy",
}
```

Otherwise, the normal check command remains:

```lua
check = {
    command = "check",
}
```

The implementation checks executable availability before enabling Clippy. It must not repeatedly launch a missing command.

Clippy diagnostics are collected through rust-analyzer's check mechanism. Do not introduce `nvim-lint` for this integration.

### 7.2 Native inlay hints

Native inlay hints are deferred.

Do not document them as implemented or add a configuration option until their behavior and lifecycle have been designed and validated.

### 7.3 Formatting

Conform owns Rust formatting. Rust-analyzer formatting capabilities remain disabled.

Do not add an automatic LSP formatting fallback or enable format-on-save specifically for Rust.

## 8. Tree-sitter integration

The Rust pack declares the `rust` parser through the existing language registry.

The shared Tree-sitter integration discovers parser metadata from language packs and manages parser installation and highlighting. Rust must not introduce a separate parser installation mechanism.

Rust Tree-sitter support provides:

- Syntax highlighting.
- Syntax-aware folding.
- Structural syntax information used by existing native workflows.

The `toml` parser remains owned by the existing data-language pack.

## 9. Automated tests

Rust tests follow the repository's existing validation conventions. They do not introduce a parallel plugin or test framework.

### 9.1 Root-resolution tests

`scripts/test-rust-roots.lua` validates root resolution using temporary project fixtures.

| Fixture | Expected result | Status |
|---|---|---|
| Standalone crate | Its own crate directory | Passed |
| Workspace member | Owning workspace directory | Passed |
| Excluded package | Appropriate package root | Passed |
| Nested workspace | Nearest applicable workspace | Passed |
| Workspace edition inheritance fixture | Cargo workspace resolution | Passed |
| `rust-project.json` project | Directory containing the project marker | Passed |

Temporary directories are cleaned up through the test cleanup pattern.

### 9.2 Edition tests

`scripts/test-rust-edition.lua` verifies:

- Explicit project edition arguments.
- Workspace-inherited edition arguments.
- The configured fallback edition.
- The final `rustfmt` argument list.

All edition validation scenarios passed. The workspace fixture produced the expected inherited edition argument. The earlier incorrect fallback expectation was corrected.

### 9.3 LSP tests

`scripts/test-rust-lsp.lua` verifies:

- rust-analyzer attaches to a temporary Cargo project.
- The resolved LSP root matches the expected project root.
- Document formatting is disabled.
- Range formatting is disabled.

The test asserts the root directory rather than merely printing it. Formatting assertions inspect the attached client's effective capabilities after the Rust attachment behavior has run.

### 9.4 Clippy tests

`scripts/test-rust-clippy.lua` verifies:

- Clippy is disabled by default.
- Enabling the option selects the `clippy` check command when available.
- Disabling the option restores the normal `check` command.

### 9.5 Tree-sitter tests

`scripts/test-rust-parser.lua` verifies that:

- The Rust pack contributes the parser mapping.
- The existing Tree-sitter lifecycle installs the missing Rust parser.
- The parser can be loaded.
- Rust source can be parsed.
- Highlighting can be activated.

These tests exercise the existing parser lifecycle rather than manually installing the parser.

### 9.6 Configuration, buffer, and keymap tests

Validation covers:

- The registry discovers and initializes the Rust pack.
- The registry consumes the pack's actual metadata schema.
- The native LSP configuration is registered.
- The Rust filetype is recognized.
- Conform registers `rustfmt`.
- Rust buffer-local options are applied.
- The `:Cargo` command is registered through the Rust integration.
- Shared LSP keymaps continue to attach.
- All four Rust Cargo mappings are registered in Rust buffers.
- The mappings are buffer-local and isolated from non-Rust buffers.
- Each mapping has the expected command and description.

The verified mappings are:

| Key | Expected right-hand side | Description |
|---|---|---|
| `<leader>cr` | `<cmd>Cargo run<CR>` | Rust: Run project |
| `<leader>cb` | `<cmd>Cargo build<CR>` | Rust: Build project |
| `<leader>ct` | `<cmd>Cargo test<CR>` | Rust: Run tests |
| `<leader>cc` | `<cmd>Cargo check<CR>` | Rust: Check project |

Offline tests do not require a running Rust toolchain or network access unless explicitly identified as integration tests.

## 10. Integration validation

Integration validation was completed with the external Rust toolchain available to the Neovim process.

On Windows, compiler and linker discovery was also investigated. The separate Windows installation guide owns system prerequisites and records the remaining shell-discovery limitation.

### 10.1 LSP attachment and root resolution

Validation covered standalone crates and workspace projects.

The checks confirmed:

- rust-analyzer starts successfully.
- The client attaches to the Rust buffer.
- The resolved root matches the expected Cargo project root.
- Document and range formatting capabilities are disabled.
- Workspace member files resolve to the expected workspace root.

### 10.2 Diagnostics and language intelligence

Rust-analyzer diagnostics and the existing shared LSP workflows were included in integration validation.

The implementation retains the shared workflows for hover, definition navigation, references, rename, code actions, and diagnostics.

### 10.3 Formatting

Formatting validation used:

```vim
:ConformInfo
:Format
```

The checks confirmed:

- Conform selects `rustfmt`.
- The formatter receives the expected edition argument.
- Explicit and workspace-inherited edition handling works for the tested fixtures.
- The configured fallback edition is used when no project edition is available.
- The formatter preserves stdin/stdout behavior.
- The resulting output is correctly formatted.
- Rust-analyzer formatting is not invoked.

### 10.4 Cargo execution

Cargo validation covered:

```vim
:Cargo check
:Cargo test
:Cargo run
```

The checks confirmed:

- The terminal opens.
- Cargo runs from the resolved project root.
- Arguments are forwarded correctly.
- Output remains visible.
- The terminal remains usable while the process runs.
- Completed output remains available.
- Missing-project handling reports the absence of a Cargo project.

The four Rust buffer-local mappings were also verified to dispatch to their corresponding native `:Cargo` commands.

### 10.5 Optional Clippy

Clippy validation confirmed that:

- The optional setting controls Clippy integration.
- The Clippy check command is selected when enabled and available.
- Disabling the option restores the normal `check` command.

### 10.6 Windows toolchain environment

Windows validation covered discovery and availability of:

- `rust-analyzer`
- `rustfmt`
- `cargo`
- `rustc`
- MSVC compiler and linker files
- Windows SDK headers and libraries

The Rust executables were available to the tested PowerShell environment. The MSVC compiler and linker files were found on disk.

However, `cl.exe` and `link.exe` were not discoverable through the current PowerShell `PATH`, including after the Visual Studio developer-shell initialization script displayed its startup banner. The Visual C++ workload was also not confirmed by the `vswhere` workload query.

A clean Cargo test project built, tested, and ran successfully. This confirms the tested Cargo workflow, but it does not establish direct MSVC executable discovery for every native dependency or build script.

Do not hardcode Visual Studio installation paths in the Rust language pack. Environment initialization belongs to operating-system and toolchain setup.

## 11. Validation and acceptance

### 11.1 Verified implementation behavior

| Area | Validation | Result |
|---|---|---|
| Rust metadata | Language registry integration | Passed |
| Cargo roots | Standalone and workspace fixtures | Passed |
| Project markers | `rust-project.json` resolution | Passed |
| LSP | rust-analyzer attachment and root assertion | Passed |
| LSP formatting | Document and range formatting disabled | Passed |
| LSP settings | Build scripts and procedural macros enabled; all features disabled | Passed |
| Clippy | Optional check-command selection | Passed |
| Rust formatter | Conform formatter resolution and fallback edition | Passed |
| Edition handling | Explicit, workspace-inherited, and fallback edition arguments | Passed |
| Buffer settings | Rust indentation and folding options | Passed |
| Rust keymaps | Four buffer-local mappings and command targets | Passed |
| Keymap isolation | Rust mappings absent from non-Rust buffers | Passed |
| Tree-sitter | Automatic parser installation and parsing | Passed |
| Cargo helper | Root resolution, command execution, and terminal output | Passed |
| Windows toolchain | Rust executables, MSVC files, and Windows SDK discovery reviewed | Passed, with shell-discovery limitation |
| Static validation | StyLua, syntax check, and whitespace validation | Passed |
| Documentation | Implementation and architecture review | Passed |

The Windows result records successful discovery of the required tools and files. It does not mean direct `cl.exe` and `link.exe` discovery through the tested PowerShell `PATH` has been resolved.

### 11.2 Repository validation

The following repository validation commands completed successfully:

```powershell
stylua --check .
nvim --headless -u NONE -l .\scripts\check-syntax.lua
git diff --check
```

Tests that depend on the actual repository configuration were run with the repository's `init.lua`.

### 11.3 Acceptance status

All Rust implementation tests, integration checks, design reviews, and documentation reviews have been completed successfully.

- [x] Validate explicit and workspace-inherited Rust edition handling.
- [x] Verify Cargo process exit-status requirements.
- [x] Complete the Windows toolchain discovery review.
- [x] Review the final documentation against the implementation.
- [x] Complete the Stage 13 Rust acceptance review.

**Rust support status: Accepted.**

No further Rust tests or validation runs are required for this accepted implementation unless its scope or implementation changes.

The remaining MSVC shell-discovery limitation belongs to the external Windows toolchain environment. It does not reopen the accepted Neovim Rust integration.

## 12. Troubleshooting

| Symptom | Possible cause | Investigation |
|---|---|---|
| rust-analyzer does not attach | Missing executable, invalid root, or server configuration issue | Check executable availability, `:checkhealth vim.lsp`, and the resolved root |
| Standard-library navigation is incomplete | Rust source component unavailable | Check `rust-src` availability |
| Rust formatting fails | Missing rustfmt or invalid Conform arguments | Inspect `:ConformInfo` and formatter arguments |
| Edition-specific syntax fails during formatting | Incorrect edition detection or fallback | Inspect the package manifest and formatter arguments |
| Workspace member uses the wrong root | Cargo root resolution issue | Compare the resolved root for each member |
| Workspace member uses the wrong edition | Edition configuration or detection issue | Inspect `edition.workspace = true` and `[workspace.package]` |
| Clippy diagnostics do not appear | Clippy unavailable, disabled, or server not reconfigured | Check the optional component and effective rust-analyzer setting |
| Formatting uses the LSP | Rust formatting capabilities remain enabled | Inspect the attached client's formatting capabilities |
| Cargo command cannot find a project | Current buffer is outside a Cargo project | Inspect the Rust root resolver result |
| Cargo command uses the wrong directory | Root resolution is incorrect | Check the root helper against a workspace fixture |
| Cargo build cannot find the linker on Windows | MSVC environment is unavailable to the build process | Follow the Windows installation guide and inspect the shell environment |

Useful Neovim diagnostics:

```vim
:checkhealth vim.lsp
:ConformInfo
:messages
```

External tool versions:

```powershell
rust-analyzer --version
rustfmt --version
cargo --version
rustc --version
```

Check Clippy only when it is enabled:

```powershell
cargo clippy --version
```

For rust-analyzer logging, set `RA_LOG` before starting Neovim using the syntax appropriate to the current shell. Keep verbose logging disabled by default.

## 13. Architecture decisions

| Decision | Policy |
|---|---|
| Language server | rust-analyzer |
| LSP configuration | Native Neovim LSP API |
| Server definitions | Existing nvim-lspconfig |
| Formatter | rustfmt through Conform |
| Formatting authority | Conform only |
| Formatting trigger | Manual by default |
| Linter | Clippy through rust-analyzer, optional |
| Linting plugin | No nvim-lint |
| Workspace handling | Cargo workspace root resolution |
| Edition handling | Explicit, workspace-inherited, and fallback edition handling |
| Cargo execution | Native terminal workflow through `:Cargo` |
| Cargo keymaps | Centralized, Rust-buffer-local mappings |
| Inlay hints | Deferred |
| Parser | Existing Tree-sitter infrastructure |
| TOML ownership | Existing data-language pack |
| Debugging | Deferred to Stage 14 |
| New plugins | None |
| Tool installation | Separate installation guide; never during startup |

### 13.1 Deferred functionality

The following remain outside the accepted Stage 13 Rust core-pack implementation:

- CodeLLDB and DAP configuration.
- Native inlay-hint configuration.
- Advanced Cargo workspace management.
- Rust-specific UI plugins.
- Automatic Rust toolchain installation.
- Experimental rust-analyzer extension commands.
- Full TOML parsing inside Rust helpers.
- Automatic format-on-save unless separately approved through the global formatting policy.

Debugging belongs to Stage 14 and must not be pulled into the Stage 13 Rust implementation.

## 14. References

Official documentation:

- [rust-analyzer – Installation](https://rust-analyzer.github.io/book/installation.html)
- [rust-analyzer – Configuration](https://rust-analyzer.github.io/book/configuration.html)
- [Cargo Book](https://doc.rust-lang.org/cargo/)
- [Cargo manifest reference](https://doc.rust-lang.org/cargo/reference/manifest.html)
- [Rust editions](https://doc.rust-lang.org/edition-guide/)
- [rustfmt](https://github.com/rust-lang/rustfmt)
- [Clippy](https://doc.rust-lang.org/clippy/)
- [Neovim LSP documentation](https://neovim.io/doc/user/lsp.html)
- [Conform.nvim](https://github.com/stevearc/conform.nvim)
- [nvim-lspconfig](https://github.com/neovim/nvim-lspconfig)

---

**Document ownership:** Stage 13 – Language Packs
**Core pack:** Rust
**Document:** `docs/architecture/rust-support.md`
**Acceptance:** Complete
**Implementation principle:** Minimum installation. Compose the rest.
