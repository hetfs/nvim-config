# Stage 13: Lua Language Support

## 1. Overview

Lua is the first core language supported by `nvim-config` and establishes the baseline for the project's shared language architecture.

The integration provides language intelligence, syntax parsing, formatting, file execution, in-memory buffer execution, and optional test-runner support.

It follows the project's native-first principle:

**Neovim owns language configuration and activation; plugins provide supporting functionality.**

The implementation reuses shared infrastructure rather than introducing separate systems for Lua.

| Capability | Selection |
|---|---|
| Language pack | `lua/langs/lua.lua` |
| Language server | LuaLS (`lua_ls`) |
| LSP configuration | Neovim native LSP API |
| Formatter | StyLua |
| Formatting integration | Conform |
| Completion | blink.cmp |
| Syntax parser | Tree-sitter `lua` |
| Optional test framework | Busted |
| Optional standalone linter | LuaCheck |
| Lua runtime | LuaJIT |

Lua support includes the following responsibilities:

- Configure LuaLS for Neovim development.
- Provide Lua syntax parsing and highlighting.
- Format Lua files through the shared formatter integration.
- Execute saved Lua files.
- Execute unsaved Lua buffer contents.
- Run project-local Busted test suites.
- Keep optional external tools independent from the language pack.
- Preserve the project's shared LSP, formatting, completion, and keymap architecture.

LuaLS, StyLua, Busted, and LuaCheck are external executables. Their installation and availability are separate from Neovim's language configuration.

## 2. Architecture

### 2.1 Language pack

The Lua language pack is located at:

```text
lua/langs/lua.lua
```

It owns Lua-specific language metadata and initializes the shared LuaLS integration.

Its responsibilities include:

- Lua formatter metadata.
- Lua Tree-sitter parser metadata.
- Lua language-server setup.
- Lua-specific language configuration.

The language pack does not own:

- Plugin installation.
- External executable installation.
- Global formatter configuration.
- Completion-engine configuration.
- General keymap registration.
- Project-wide dependency provisioning.

Those responsibilities remain with their respective shared modules.

### 2.2 Shared architecture

| Component | Responsibility |
|---|---|
| `lua/langs/lua.lua` | Lua language metadata and setup |
| `lua/lsp/servers/lua_ls.lua` | Shared LuaLS configuration |
| `lua/config/lsp.lua` | Shared LSP infrastructure |
| `lua/config/format.lua` | Shared formatter configuration |
| `lua/config/keymaps.lua` | Lua execution and test mappings |
| `lua/config/autocmds.lua` | Shared autocommand behavior |
| `lua/plugins/conform.lua` | Formatter integration |
| `lua/plugins/treesitter.lua` | Parser installation and highlighting |
| `lua/plugins/blink-cmp.lua` | Completion integration |

The language registry discovers and initializes root-level language packs under `lua/langs/`. Lua does not require a separate user-controlled activation setting.

### 2.3 Native-first LSP design

LuaLS is configured through Neovim's native LSP interfaces:

- `vim.lsp.config()`
- `vim.lsp.enable()`

The `nvim-lspconfig` plugin may provide the maintained server definition, but Neovim owns configuration and activation.

The implementation must not use the legacy `require("lspconfig").lua_ls.setup()` pattern.

This preserves the project's separation between:

1. Server definitions.
2. Native LSP configuration.
3. Server activation.
4. Language-specific metadata.

## 3. Lua language configuration

### 3.1 Language pack responsibilities

The Lua language pack provides the metadata required by the shared language infrastructure.

Its configuration covers:

- Lua filetype support.
- StyLua formatter selection.
- Tree-sitter Lua parser selection.
- LuaLS integration.

The formatter and parser metadata remain part of the language pack rather than being duplicated in unrelated global configuration modules.

### 3.2 Lua language metadata

The Lua language pack uses:

| Filetype | Formatter | Tree-sitter parser |
|---|---|---|
| `lua` | `stylua` | `lua` |

The shared formatter and Tree-sitter integrations consume this metadata.

The language pack does not install the formatter or parser independently.

## 4. LuaLS integration

### 4.1 Overview

LuaLS is the primary language server for Lua development.

It provides:

- Diagnostics.
- Completion.
- Hover information.
- Definition and reference navigation.
- Signature help.
- Workspace-aware analysis.
- Inlay hints.

The server configuration is located at:

```text
lua/lsp/servers/lua_ls.lua
```

The Lua language pack initializes this shared integration.

### 4.2 Runtime configuration

LuaLS is configured to use LuaJIT as its runtime.

This matches Neovim's Lua execution environment and provides the appropriate runtime assumptions for Neovim configuration development.

### 4.3 Neovim globals

The server configuration defines `vim` as a recognized global.

This prevents LuaLS from reporting Neovim's global API as undefined throughout configuration files.

The configuration also includes the Neovim runtime and `luv` library in the workspace library.

These libraries provide LuaLS with the definitions required to understand:

- Neovim's `vim` API.
- Neovim runtime modules.
- Libuv functionality exposed through `vim.uv` and related interfaces.

### 4.4 Inlay hints

LuaLS inlay hints are enabled.

Inlay hints provide additional type and parameter information without modifying source files.

Their presentation remains subject to Neovim's native LSP and buffer behavior.

### 4.5 Formatting ownership

LuaLS formatting is disabled.

StyLua is the selected Lua formatter, and Conform owns formatting through the shared formatting workflow.

Disabling LuaLS formatting avoids competing formatting providers and keeps formatter selection consistent across supported languages.

### 4.6 Telemetry

LuaLS telemetry is disabled.

The configuration does not enable language-server telemetry as part of the Lua integration.

### 4.7 Project-specific configuration

Project-specific LuaLS configuration is respected.

The server allows project configuration files such as:

```text
.luarc.json
.luarc.jsonc
```

to take precedence over shared defaults.

This allows individual Lua projects to define their own runtime, diagnostics, library paths, and workspace settings without requiring changes to the global Neovim configuration.

### 4.8 Workspace root handling

LuaLS workspace-root resolution handles nullable initialization values, including `vim.NIL`.

The root-resolution logic must distinguish between:

- A valid initialization value.
- An explicitly null value.
- An absent value.
- A fallback root when no project-specific root is available.

This prevents nullable LSP initialization data from being treated as an ordinary Lua value.

### 4.9 External dependency

LuaLS is an external executable.

The language pack does not install it automatically, and the project does not use Mason to manage it.

The executable must be available through Neovim's `PATH`.

## 5. Formatting

### 5.1 StyLua

StyLua is the selected formatter for Lua.

It is responsible for consistent Lua formatting across:

- Language packs.
- Configuration modules.
- Plugin specifications.
- Lua scripts.
- Lua test files.

Formatting is integrated through Conform.

### 5.2 Manual formatting

The shared manual formatting command is:

```vim
:Format
```

The associated mapping is:

```text
<leader>cf
```

The mapping is buffer-local where registered through the existing language-aware keymap architecture.

### 5.3 Formatting policy

Lua support follows the project's shared formatting policy:

- StyLua is the selected formatter.
- Conform owns formatter execution.
- LuaLS formatting is disabled.
- Manual formatting is supported.
- Format-on-save is not enabled by this language integration.
- Formatter installation is not performed automatically.

This avoids introducing a Lua-specific formatting framework.

### 5.4 External dependency

StyLua must be available through `PATH` for Conform to execute it.

The language pack does not install StyLua.

## 6. Tree-sitter integration

### 6.1 Parser

Lua uses the Tree-sitter parser:

```text
lua
```

The parser provides syntax parsing and highlighting for Lua buffers.

### 6.2 Parser ownership

The Lua language pack declares the parser metadata.

The shared Tree-sitter integration owns:

- Parser registration.
- Parser installation.
- Parser availability checks.
- Highlighting configuration.
- Shared parser lifecycle behavior.

The language pack does not install or configure a separate Tree-sitter plugin.

### 6.3 Validation

Lua parser validation covers:

- Parser availability.
- Successful parsing of Lua source.
- Syntax highlighting.
- Compatibility with the shared Tree-sitter integration.

Parser installation and runtime availability are separate concerns. A parser declared in language metadata must still be available in the local Neovim environment.

## 7. Lua execution workflows

Lua support provides three buffer-local mappings for file execution, in-memory execution, and test execution.

The mappings are registered through:

```text
lua/config/keymaps.lua
```

They are associated with Lua buffers through the existing language-aware keymap registration.

### 7.1 Execution mappings

| Mapping | Description | Action |
|---|---|---|
| `<leader>cr` | Run Lua file | Execute the saved file using `:luafile %`. |
| `<leader>cb` | Run Lua buffer | Execute the current buffer contents, including unsaved changes. |
| `<leader>ct` | Run Lua tests | Execute the project's Busted test suite. |

These mappings intentionally reuse key sequences across language packs. Buffer-local registration ensures that the current filetype determines the action.

### 7.2 Run Lua file

Mapping:

```text
<leader>cr
```

The file execution mapping uses Neovim's native command:

```vim
:luafile %
```

This executes the current file using Neovim's Lua runtime.

The file must be saved before execution if the latest buffer changes should be included.

This workflow is appropriate for:

- Lua scripts.
- Standalone configuration files.
- Utility scripts.
- Lua files that depend on the current Neovim environment.

Execution errors are reported through Neovim's normal error handling and notifications where implemented by the mapping.

### 7.3 Run Lua buffer

Mapping:

```text
<leader>cb
```

The buffer execution mapping runs the current buffer contents directly.

It uses Lua's:

- `load()`
- `pcall()`

The workflow compiles the in-memory buffer contents and executes the resulting function.

Unlike `:luafile %`, it does not require the file to be saved.

This is useful when testing changes to a Lua configuration module before writing them to disk.

Compilation and runtime errors are reported through Neovim notifications.

The workflow must not silently treat compilation failures or runtime errors as successful execution.

### 7.4 Execution boundaries

The two execution mappings serve different purposes.

| Behavior | `<leader>cr` | `<leader>cb` |
|---|---|---|
| Execution source | Saved file | Current buffer contents |
| Includes unsaved changes | No | Yes |
| Uses `:luafile %` | Yes | No |
| Uses `load()` | No | Yes |
| Uses `pcall()` | Neovim command handling | Yes |

Neither mapping installs dependencies or starts an external Lua runtime.

Both execute through Neovim's embedded Lua environment.

## 8. Busted test integration

### 8.1 Overview

Busted is the selected Lua test framework.

It is an optional external development dependency rather than a Neovim plugin.

The Lua test mapping invokes the `busted` executable from the detected Lua project root.

### 8.2 Test mapping

Mapping:

```text
<leader>ct
```

The mapping starts the project's Busted test suite.

The runner is responsible for:

- Resolving the Lua project root.
- Checking whether Busted is available through `PATH`.
- Discovering the expected test location.
- Executing Busted asynchronously.
- Capturing standard output.
- Capturing standard error.
- Reporting the process exit code.
- Displaying the result in a bottom split.

### 8.3 Project-root discovery

The test runner uses the following project markers:

- `.busted`
- `.git`
- `spec`

These markers help identify the relevant Lua project root.

Project discovery must avoid selecting unrelated nested projects.

The current Lua project context should determine which test suite is executed rather than indiscriminately searching unrelated directories.

### 8.4 Conventional test layout

A conventional Busted project uses:

```text
project/
├── .busted
└── spec/
    └── example_spec.lua
```

The conventional test filename pattern is:

```text
*_spec.lua
```

Projects may customize test discovery through Busted configuration.

The runner must respect the project's configured test discovery behavior where supported.

### 8.5 Test discovery failures

A project without discoverable test files must report the discovery failure.

An empty test run must not be reported as a successful test run merely because the Busted process exits without an error.

The distinction between successful execution and successful test discovery must remain explicit.

### 8.6 Asynchronous execution

Busted runs through Neovim's `vim.system()` API.

The implementation must avoid blocking the editor while tests execute.

The runner captures:

- Standard output.
- Standard error.
- Process exit code.

The result is displayed in a bottom split.

Buffer updates and notifications are scheduled through:

```lua
vim.schedule()
```

This ensures that Neovim UI APIs are called from the appropriate event context rather than directly from a fast-event callback.

### 8.7 Result reporting

The runner reports successful and unsuccessful test runs.

A test result must retain the process exit status so that failures are not hidden by output formatting.

The output buffer should make the command result understandable without requiring the user to inspect a separate terminal process.

### 8.8 Missing Busted dependency

Before execution, the runner checks whether the `busted` executable is available through `PATH`.

If Busted is unavailable:

- Display an actionable warning.
- Do not attempt to install Busted.
- Do not start a test process.
- Do not report a successful test run.

Busted remains optional. Lua editing, LSP, formatting, and direct file execution do not depend on it.

### 8.9 Installation

Install Busted separately through LuaRocks:

```powershell
luarocks install busted
```

Verify the executable:

```powershell
busted --version
```

The executable must be available through Neovim's `PATH`.

Documentation:

- [Busted documentation](https://lunarmodules.github.io/busted/)
- [Busted on LuaRocks](https://luarocks.org/modules/lunarmodules/busted)

## 9. LuaCheck

### 9.1 Overview

LuaCheck is an optional standalone Lua linter.

It is not part of the LuaLS diagnostics workflow.

Installing LuaCheck does not automatically enable editor diagnostics or change the language-server configuration.

A separate integration and plugin-admission decision would be required before connecting it to Neovim's diagnostic workflow.

### 9.2 Installation

LuaCheck is distributed through LuaRocks.

Install it separately:

```powershell
luarocks install luacheck
```

Verify the executable:

```powershell
luacheck --version
```

The executable must be available through `PATH` when invoking it from a terminal.

### 9.3 Ownership boundary

LuaCheck remains independent of:

- LuaLS configuration.
- Conform formatting.
- Tree-sitter parsing.
- Busted test execution.
- The Lua language pack's activation.

The current integration does not configure LuaCheck as an automatic editor diagnostic source.

## 10. External dependencies

Lua support uses several external executables.

| Dependency | Purpose | Requirement |
|---|---|---|
| LuaLS | Language intelligence | Required for LSP features |
| StyLua | Lua formatting | Required for configured formatting |
| Busted | Lua test execution | Optional |
| LuaCheck | Standalone Lua linting | Optional |
| LuaRocks | Lua package and tool installation | Required only when using LuaRocks to install optional tools |

The Lua runtime itself is provided by Neovim's embedded LuaJIT environment.

The language pack does not install external tools.

### 10.1 Dependency availability

External executables must be available through the environment inherited by Neovim.

A tool working in a separate terminal does not necessarily mean that an already-running Neovim process can find it.

When an executable is missing, verify:

- The executable is installed.
- Its installation directory is included in `PATH`.
- Neovim was launched with the updated environment.
- The executable can be resolved from Neovim.

### 10.2 Installation policy

The integration does not:

- Install LuaLS automatically.
- Install StyLua automatically.
- Install Busted automatically.
- Install LuaCheck automatically.
- Add Mason as an external tool manager.
- Modify the user's LuaRocks configuration.
- Download tools during Neovim startup.

External dependency provisioning remains separate from language configuration.

## 11. Keymap ownership

Lua execution mappings are registered centrally through:

```text
lua/config/keymaps.lua
```

The Lua-specific registration function is:

```lua
M.lua(bufnr)
```

The mappings are buffer-local and should only apply to Lua buffers.

| Mapping | Purpose |
|---|---|
| `<leader>cr` | Execute the saved Lua file |
| `<leader>cb
