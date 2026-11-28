 # Debugging (DAP)

## Status

**Core implementation validated — additional language integrations and cross-platform validation remain outstanding.**

The native-first Neovim Debug Adapter Protocol (DAP) integration is implemented and operational for the currently supported workflows.

The following have been successfully configured and tested:

- Core `nvim-dap` initialization.
- Centralized debugger adapter registration.
- LLDB adapter discovery and registration.
- Lua debugging through OSV.
- C and C++ debugging through LLDB.
- DAP UI integration.
- Inline debugging information through DAP virtual text.
- Centralized DAP keymaps.
- Breakpoint management.
- Debug session lifecycle management.
- Automatic DAP UI cleanup after session termination.

**Interactive validation:** All nine recorded DAP tests passed.

The current implementation is validated in the existing Windows Neovim environment. Linux and macOS remain unverified.

Plugin selection is final. Remaining work concerns additional language integrations, external dependency documentation, automated regression coverage, and cross-platform validation—not further plugin evaluation.

---

## 1. Objective

Establish a modular, native-first debugging environment for Neovim using the Debug Adapter Protocol (DAP).

The integration must provide:

- Breakpoint management.
- Debug session lifecycle management.
- Stepping through code.
- Variable, scope, and expression inspection.
- Debug console and REPL access.
- Language-specific debugging.
- Cross-platform support for Windows, Linux, and macOS.
- Explicit external dependency management.
- Automated smoke validation and documented interactive tests.

**Minimum supported Neovim:** 0.12  
**Documentation target:** 0.13

---

## 2. Architecture and boundaries

The debugging integration remains independent of the LSP configuration.

It follows the existing native-first configuration architecture and uses the separation between plugin declarations, shared configuration modules, language-specific configurations, and centralized keymaps.

### Component responsibilities

| Component | Responsibility |
|---|---|
| `nvim-dap` | Core DAP client and debugging sessions |
| `nvim-dap-ui` | Debugging interface |
| `nvim-nio` | Required asynchronous dependency for DAP UI |
| `nvim-dap-virtual-text` | Inline variable and expression information |
| `lua/config/dap/adapters.lua` | Shared debugger adapter definitions |
| `lua/config/dap/setup.lua` | DAP initialization, adapter registration, UI, and language setup |
| `lua/langs/lua/dap.lua` | Neovim Lua debugging configurations |
| `lua/langs/c/dap.lua` | C debugging configurations |
| `lua/langs/cpp/dap.lua` | C++ debugging configurations |
| `lua/config/keymaps.lua` | All user-facing DAP keymaps |
| External dependencies | Debugger executables, runtimes, and adapter packages |
| Smoke tests | Configuration and integration validation |

The language-pack entry points are separate from their DAP feature modules:

- `lua/langs/c/c.lua`
- `lua/langs/cpp/cpp.lua`
- `lua/langs/lua/lua.lua`

The integration does not introduce another plugin manager or silently install external dependencies.

All user-facing keymaps remain centralized in:

```text
lua/config/keymaps.lua
```

### Architectural principles

- Keep plugin declarations separate from DAP configuration.
- Keep adapter definitions separate from language launch configurations.
- Keep shared adapter registration centralized.
- Avoid duplicate adapter registration.
- Do not introduce another plugin-management framework.
- Avoid unnecessary abstraction layers.
- Keep debugger executables and runtimes independent of Neovim plugin installation.
- Implement language-specific modules incrementally, based on validated debugging workflows.
- Keep DAP independent of LSP configuration.
- Give each language its own directory and matching language-pack entry point.
- Keep feature modules such as `dap.lua`, `lsp.lua`, and `format.lua` separate from language-pack entry points.
- Do not automatically discover arbitrary feature modules as language packs.

---

## 3. Final plugin selection

Plugin selection is finalized. No plugin is awaiting evaluation.

| Plugin | Repository | Decision |
|---|---|---|
| `nvim-dap` | [mfussenegger/nvim-dap](https://github.com/mfussenegger/nvim-dap) | Approved |
| `nvim-dap-ui` | [rcarriga/nvim-dap-ui](https://github.com/rcarriga/nvim-dap-ui) | Approved |
| `nvim-nio` | [nvim-neotest/nvim-nio](https://github.com/nvim-neotest/nvim-nio) | Approved dependency |
| `nvim-dap-virtual-text` | [theHamsta/nvim-dap-virtual-text](https://github.com/theHamsta/nvim-dap-virtual-text) | Approved |
| OSV | [jbyuki/one-small-step-for-vimkind](https://github.com/jbyuki/one-small-step-for-vimkind) | Approved |

The implementation uses the existing `vim.pack` architecture.

The plugin declarations are maintained in the existing staged plugin configuration.

Approval does not automatically mean that an integration has been implemented or validated. Each plugin and external dependency must be evaluated against its actual role in the configuration.

---

## 4. Language debugger selection

The debugger choices are finalized.

| Language | Debugger or adapter | Current status |
|---|---|---|
| C | LLVM LLDB DAP (`lldb-dap`) | Implemented and tested |
| C++ | LLVM LLDB DAP (`lldb-dap`) | Implemented and tested |
| Rust | LLVM LLDB DAP (`lldb-dap`) | Planned |
| Python | `debugpy` | Planned |
| JavaScript/TypeScript | `vscode-js-debug` | Planned |
| PowerShell | PowerShell Editor Services | Planned |
| Go | Delve | Planned; optional integration |
| Standalone Lua | EmmyLua DAP | Planned |
| Neovim Lua | OSV | Implemented and tested |
| Bash | Bash Debug | Planned |

C and C++ use the same centrally registered LLDB adapter. Their language launch configurations are maintained in separate language-specific DAP modules.

Rust is intended to reuse the LLDB adapter, but its launch configuration has not yet been implemented.

OSV is specifically for Lua code running inside Neovim. It is not a replacement for a standalone Lua debugger.

The selected debugger integrations must be implemented and validated individually. Compatibility differences between operating systems must be handled in the relevant adapter or platform-specific configuration.

---

## 5. Lua debugging

### 5.1 Neovim Lua runtime — OSV

Repository: [one-small-step-for-vimkind](https://github.com/jbyuki/one-small-step-for-vimkind)

**Status: Implemented and tested.**

OSV is used to debug Lua code running inside Neovim itself.

Supported debugging targets include:

- Neovim configuration files.
- Lua plugins.
- Lua scripts executed inside Neovim.
- Neovim runtime behavior.

The implementation uses the centrally registered `nlua` adapter.

The adapter defaults to:

```lua
{
  host = "127.0.0.1",
  port = 8086,
}
```

The target Neovim instance starts the OSV server:

```lua
require("osv").launch({
  port = 8086,
})
```

The debugging client attaches using the `nlua` adapter.

The current language configuration is:

```text
lua/langs/lua/dap.lua
```

It provides two configurations:

1. `Run this file` — starts the OSV debugging workflow through the registered adapter.
2. `Attach to running Neovim (8086)` — attaches to an existing OSV server.

The standard two-instance workflow is:

1. Start the target Neovim instance.
2. Start the OSV server in that instance.
3. Open a second Neovim instance as the debugging client.
4. Set breakpoints in the client.
5. Attach to the target instance.
6. Execute the target Lua code.
7. Inspect variables and step through execution.

The following workflow has been tested successfully:

- OSV adapter registration.
- Attachment to a running Neovim instance.
- Breakpoint activation.
- Lua execution and debugging.

The two-instance workflow is validated.

### 5.2 Standalone Lua — EmmyLua DAP

Repository: [EmmyLua DAP](https://github.com/EmmyLuaLs/emmylua_dap)

**Status: Selected; implementation outstanding.**

EmmyLua DAP is intended to provide standalone Lua debugging.

Its implementation must account for:

- The `emmylua_dap` executable.
- The matching `emmy_core` native module.
- Native module extensions: `.dll`, `.so`, and `.dylib`.
- Operating-system and CPU architecture compatibility.
- Lua ABI compatibility.
- LuaJIT compatibility.
- Explicit executable and module paths.
- A real DAP launch and debugging session.

The application being debugged must load `emmy_core` and initialize its debugging connection.

Do not download or install debugger artifacts automatically during Neovim startup.

Record the selected release, artifact filename, platform, architecture, checksum, installation path, and supported Lua runtime.

Keep standalone Lua debugging separate from OSV configuration.

---

## 6. C and C++ debugging

**Status: Implemented and tested.**

C and C++ use the shared LLVM LLDB DAP adapter.

The shared adapter is defined in:

```text
lua/config/dap/adapters.lua
```

The adapter registration is owned by:

```text
lua/config/dap/setup.lua
```

The language-specific launch configurations are maintained separately:

```text
lua/langs/c/dap.lua
lua/langs/cpp/dap.lua
```

The language-pack entry points are:

```text
lua/langs/c/c.lua
lua/langs/cpp/cpp.lua
```

### 6.1 Adapter

The current LLDB adapter definition is:

```lua
M.lldb = {
  type = "executable",
  command = "lldb-dap",
}
```

The debugger executable must be available on the Neovim process's `PATH`.

### 6.2 Launch configuration

The C and C++ configurations:

- Use the `lldb` adapter.
- Launch an existing compiled executable.
- Prompt for the executable path.
- Use the current working directory.
- Stop at program entry.
- Accept command-line arguments.
- Use the same shared launch configuration structure.
- Remain independently maintained in their respective language modules.

The debugger does not compile source files automatically.

Compile C with debug information:

```powershell
gcc -g -O0 main.c -o main.exe
```

Compile C++ with debug information:

```powershell
g++ -g -O0 main.cpp -o main.exe
```

The executable and debugger must belong to compatible environments. A Windows Neovim process requires a compatible Windows debugger and executable; a WSL Neovim process requires the corresponding Linux debugger and executable.

### 6.3 Validation

Both C and C++ debugging have passed interactive tests.

The validation confirmed:

- LLDB adapter discovery.
- Launch configuration availability.
- Executable selection.
- Debugger startup.
- Breakpoint handling.
- Execution control.
- Successful debugging sessions.

The current implementation is validated in the existing Windows environment.

Linux and macOS validation remain outstanding.

---

## 7. Current file structure

The current implementation uses the following structure:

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
│   ├── c/
│   │   ├── c.lua
│   │   └── dap.lua
│   │
│   ├── cpp/
│   │   ├── cpp.lua
│   │   └── dap.lua
│   │
│   └── lua/
│       ├── lua.lua
│       └── dap.lua
│
└── plugins/
    └── dap.lua
```

This represents the C, C++, and Lua DAP architecture. Other existing language packs may also be present in `lua/langs/`.

### 7.1 File responsibilities

| File | Responsibility |
|---|---|
| `lua/plugins/dap.lua` | Install DAP plugins |
| `lua/config/dap/adapters.lua` | Defines shared debugger adapters |
| `lua/config/dap/setup.lua` | Initializes DAP, registers adapters, configures UI, and loads implemented DAP modules |
| `lua/langs/c/c.lua` | C language-pack entry point |
| `lua/langs/c/dap.lua` | Defines C debugging configurations |
| `lua/langs/cpp/cpp.lua` | C++ language-pack entry point |
| `lua/langs/cpp/dap.lua` | Defines C++ debugging configurations |
| `lua/langs/lua/lua.lua` | Lua language-pack entry point |
| `lua/langs/lua/dap.lua` | Defines OSV debugging configurations |
| `lua/config/keymaps.lua` | Defines centralized debugging keymaps |
| `lua/langs/init.lua` | Discovers language packs and aggregates enabled language metadata |
| `init.lua` | Controls startup and module loading |

The shared DAP setup is invoked through:

```lua
require("config.dap.setup").setup()
```

The shared setup explicitly loads the implemented DAP modules:

```lua
require("langs.lua.dap").setup()
require("langs.c.dap").setup()
require("langs.cpp.dap").setup()
```

The shared adapter registry is responsible for registering `lldb` and `nlua`.

Language modules must not duplicate shared adapter registration.

### 7.2 Language-pack discovery and DAP feature modules

Language-pack discovery is maintained separately in:

```text
lua/langs/init.lua
```

The registry supports these language-pack layouts:

```text
lua/langs/name.lua
lua/langs/name/name.lua
```

For the current C and C++ structure:

```text
lua/langs/c/c.lua
lua/langs/cpp/cpp.lua
```

The registry discovers each language through its matching entry point.

Other files in a language directory are feature modules or helpers. They are not automatically registered as language packs.

For example:

```text
lua/langs/c/dap.lua
lua/langs/cpp/dap.lua
lua/langs/lua/dap.lua
```

These DAP modules are loaded independently by `config.dap.setup`.

The registry does not discover or load DAP feature modules.

Language activation remains controlled by:

```text
lua/config/languages.lua
```

C and C++ are activated independently:

```lua
return {
  packs = {
    c = true,
    cpp = true,
  },
}
```

Do not use `c_cpp` as a language-pack name.

### 7.3 Future language structure

Introduce additional language modules incrementally as their implementations are completed.

The intended future structure is:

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
│   ├── c/
│   │   ├── c.lua
│   │   └── dap.lua
│   │
│   ├── cpp/
│   │   ├── cpp.lua
│   │   └── dap.lua
│   │
│   ├── lua/
│   │   ├── lua.lua
│   │   └── dap.lua
│   │
│   ├── rust/
│   │   └── dap.lua
│   │
│   ├── python/
│   │   └── dap.lua
│   │
│   ├── javascript/
│   │   └── dap.lua
│   │
│   ├── powershell/
│   │   └── dap.lua
│   │
│   ├── go/
│   │   └── dap.lua
│   │
│   └── bash/
│       └── dap.lua
│
└── plugins/
    └── dap.lua
```

This is a future target, not the current repository state.

A future language directory containing only a DAP feature module is not automatically a language pack. When that language's general language-pack entry point is implemented, add the matching file:

```text
lua/langs/name/name.lua
```

Do not create empty files or placeholder directories for integrations that have not started.

---

## 8. Debugging UI

**Status: Implemented and tested.**

The debugging interface uses:

- `nvim-dap-ui` for the debugging interface.
- `nvim-nio` as the asynchronous dependency.
- `nvim-dap-virtual-text` for inline variable and expression information.

The shared UI configuration is maintained in:

```text
lua/config/dap/setup.lua
```

The current implementation includes:

- DAP UI layouts.
- Floating windows.
- UI controls and icons.
- Indentation and rendering options.
- DAP virtual text.
- Custom breakpoint and debugging signs.
- A dedicated stopped-line highlight group.
- Automatic UI opening after session initialization.
- Automatic UI closure before session termination or exit.

### UI lifecycle requirements

The UI must:

- Open when a debugging session starts.
- Close when a debugging session terminates.
- Avoid duplicate UI windows.
- Preserve normal editor workflows.
- Avoid interfering with existing window and terminal management.

**Validation result:** The UI opens and closes correctly, and automatic cleanup after session termination has passed testing.

---

## 9. Keymap contract

All user-facing DAP keymaps are centralized in:

```text
lua/config/keymaps.lua
```

The debugging namespace is:

```text
<leader>d
```

The current validated mappings are:

| Keymap | Action |
|---|---|
| `<leader>db` | Toggle breakpoint |
| `<leader>dB` | Set conditional breakpoint |
| `<leader>dX` | Clear all breakpoints |
| `<leader>dc` | Run / continue |
| `<leader>dC` | Run to cursor |
| `<leader>dg` | Go to line |
| `<leader>di` | Step into |
| `<leader>do` | Step out |
| `<leader>dO` | Step over |
| `<leader>dP` | Pause execution |
| `<leader>dl` | Run last configuration |
| `<leader>ds` | Disconnect |
| `<leader>dt` | Terminate debugging |
| `<leader>dr` | Toggle DAP REPL |
| `<leader>du` | Toggle DAP UI |
| `<leader>dw` | Inspect variable using hover widget |
| `<leader>de` | Evaluate expression |

The conditional breakpoint mapping uses `vim.ui.input` and does nothing when the prompt is cancelled or left empty.

The distinction between disconnect and terminate is intentional:

- `dap.disconnect()` disconnects the debugging client.
- `dap.terminate()` terminates the active debugging session.

The keymaps use descriptive metadata with the `DAP:` prefix.

All listed mappings have been checked and registered successfully.

---

## 10. External dependency management

External debugger executables and runtimes are managed separately from plugin installation.

Requirements:

- No silent downloads.
- No automatic debugger installation during startup.
- Explicit installation instructions.
- Version and platform documentation.
- Executable discovery and validation.
- Clear diagnostics for missing dependencies.
- Environment-variable overrides where appropriate.
- No hard-coded user-specific paths.
- No assumptions that a debugger installed on one platform exists on another.

For C and C++, `lldb-dap` must be available on the Neovim process's `PATH`.

The following dependencies remain to be documented and validated as their integrations are implemented:

| Integration | External dependency |
|---|---|
| C/C++ | LLVM `lldb-dap` |
| Rust | LLVM `lldb-dap` |
| Python | `debugpy` |
| JavaScript/TypeScript | `vscode-js-debug` and Node.js |
| PowerShell | PowerShell Editor Services |
| Go | Delve |
| Standalone Lua | EmmyLua DAP and matching `emmy_core` |
| Neovim Lua | OSV |
| Bash | Bash Debug and BashDB |

Debugger paths must be configurable without modifying the shared DAP architecture.

The Bash Debug VSIX and EmmyLua artifacts require explicit acquisition and installation instructions.

---

## 11. Validation strategy

Validation consists of static checks, automated smoke tests, interactive debugging tests, and platform-specific testing.

### 11.1 Static validation

Run:

```powershell
nvim -l scripts/check-syntax.lua
stylua --check .
```

### 11.2 General smoke validation

Run:

```powershell
$env:NVIM_APPNAME = "nvim-config"
nvim --headless "+luafile scripts/smoke.lua"
```

### 11.3 Stage 31 smoke validation

The dedicated DAP smoke suite should be maintained at:

```text
scripts/smoke/suites/dap.lua
```

The suite should validate:

- DAP module loading.
- Required plugin availability.
- Adapter registration.
- Implemented language configuration loading.
- Keymap registration.
- Dependency diagnostics.
- Configuration errors and missing modules.

Run:

```powershell
$env:SMOKE_ONLY = "stage31_dap"
nvim --headless "+luafile scripts/smoke.lua"
Remove-Item Env:SMOKE_ONLY
```

The smoke suite validates configuration and integration structure. It does not replace real debugger sessions.

Only require language configuration modules that have actually been implemented.

### 11.4 Interactive validation

For each implemented debugger, verify:

1. Adapter startup.
2. Launch or attach.
3. Breakpoint creation and activation.
4. Step into, step over, and step out.
5. Variable and scope inspection.
6. Expression evaluation.
7. Continue and termination.
8. Process cleanup.
9. No orphaned debugger processes.

For OSV, verify the two-instance workflow.

For EmmyLua, verify the exact executable, native module, and runtime combination.

For Bash on Windows, verify WSL path mapping and cleanup.

### 11.5 Current DAP test results

**All nine recorded tests passed.**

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

**Overall result: 9/9 passed.**

These results validate the current implementation and tested workflows. They do not establish that unimplemented language integrations or untested operating systems work.

### 11.6 Platform matrix

| Platform | Current status | Required validation |
|---|---|---|
| Windows | Current environment tested | Native LLDB, Lua OSV, C/C++, and process cleanup |
| Linux | Unverified | Native debugger integrations and Bash |
| macOS | Unverified | Native debugger integrations and Homebrew Bash |

Test each supported platform independently.

A platform that has not been tested must be recorded as **unverified**, not passed.

---

## 12. Implementation phases

Implementation proceeds incrementally. The core DAP architecture and initial language integrations are already validated.

### Phase 01 — Core DAP architecture

**Status: Complete**

- Preserve the existing DAP directory structure.
- Confirm plugin declaration and loading through `vim.pack`.
- Confirm DAP initialization order.
- Validate `nvim-dap` loading.
- Preserve centralized debugging keymaps.
- Confirm LLDB executable discovery.
- Confirm LLDB adapter registration.
- Keep adapter definitions independent of language launch configurations.

**Exit criteria:** Core DAP loads without errors, the adapter is registered, and the configuration structure remains intact.

### Phase 02 — C debugging

**Status: Complete**

- Create a dedicated C test program.
- Compile with debug symbols and without optimization.
- Configure a C launch configuration.
- Launch the executable through `lldb-dap`.
- Verify breakpoint handling.
- Verify variable inspection and execution control.
- Verify clean termination.
- Maintain the C configuration in `lua/langs/c/dap.lua`.

**Exit criteria:** C debugging works interactively.

### Phase 03 — Shared adapter architecture and native language configurations

**Status: Complete for the implemented C, C++, and Lua integrations**

- Preserve `config/dap/adapters.lua` and `config/dap/setup.lua`.
- Introduce language modules under `lua/langs/`.
- Maintain the C language pack in `lua/langs/c/c.lua`.
- Maintain the C DAP configuration in `lua/langs/c/dap.lua`.
- Maintain the C++ language pack in `lua/langs/cpp/cpp.lua`.
- Maintain the C++ DAP configuration in `lua/langs/cpp/dap.lua`.
- Maintain Lua configurations in `lua/langs/lua/dap.lua`.
- Reuse the shared LLDB adapter for C and C++.
- Validate adapter registration and language configuration loading.
- Keep language-pack discovery separate from DAP feature-module loading.

Outstanding:

- Rust language configuration.
- Additional native debugger validation on Linux and macOS.

**Exit criteria:** The shared adapter architecture works with all currently implemented native language integrations.

### Phase 04 — Remaining language integrations

**Status: Outstanding**

- Implement Python with debugpy.
- Implement JavaScript and TypeScript with vscode-js-debug.
- Implement PowerShell with PowerShell Editor Services.
- Implement Go with Delve as an optional integration.
- Implement standalone Lua with EmmyLua DAP.
- Implement Bash Debug.

OSV is already implemented and tested.

Each additional integration must have explicit dependencies, launch configurations, diagnostics, and interactive validation.

**Exit criteria:** Each implemented integration passes its applicable interactive tests. Unimplemented integrations remain explicitly outstanding.

### Phase 05 — External dependencies

**Status: Partially complete**

- Document LLDB installation and executable discovery.
- Document debugger installation for remaining integrations.
- Pin external adapter versions where applicable.
- Add explicit path overrides.
- Validate executable discovery.
- Add platform-specific resolution.
- Verify native module compatibility.
- Document required runtimes and supporting utilities.

**Exit criteria:** External dependencies can be discovered and validated without automatic installation or user-specific hard-coded paths.

### Phase 06 — UI and workflow integration

**Status: Complete for the current implementation**

- Configure `nvim-dap-ui`.
- Integrate `nvim-nio`.
- Configure `nvim-dap-virtual-text`.
- Validate UI startup and shutdown.
- Validate breakpoint signs and debugging highlights.
- Validate centralized keymaps.
- Verify terminal and window behavior.
- Confirm that DAP remains independent of LSP.

**Exit criteria:** Current UI lifecycle and editor workflow integration work without disrupting existing configuration behavior.

### Phase 07 — Platform validation

**Status: Outstanding**

- Validate Windows native debugger integrations.
- Validate Windows and WSL Bash integration.
- Test Linux.
- Test macOS and Homebrew Bash.
- Verify debugger process cleanup.
- Record platform-specific limitations.

**Exit criteria:** Each tested platform has documented results. Untested platforms remain unverified.

### Phase 08 — Regression and closeout

**Status: Outstanding**

- Run syntax validation.
- Run formatting checks.
- Run the complete smoke suite.
- Run the dedicated DAP smoke suite.
- Complete interactive debugging tests.
- Update documentation and plugin inventory.
- Record verified platform coverage.

**Exit criteria:** All Stage 31 completion criteria are satisfied.

---

## 13. Completion criteria

Stage 31 must not be marked complete until:

- All approved plugins are integrated.
- The core DAP configuration loads without errors.
- Required adapters are registered correctly.
- All selected language configurations are implemented or explicitly excluded from the supported scope.
- External dependencies are documented and discoverable.
- Debug sessions can launch or attach successfully.
- Breakpoints, stepping, inspection, evaluation, and termination work.
- UI lifecycle behavior is correct.
- No keymap collisions remain.
- Windows, Linux, and macOS validation results are documented.
- Bash WSL path mapping and process cleanup are verified.
- EmmyLua executable and native module compatibility are verified.
- OSV two-instance debugging is verified.
- Static checks and smoke tests pass.

Do not mark an integration as complete based only on successful module loading.

The current C, C++, and OSV integrations have passed interactive validation. That does not imply that the remaining language integrations are complete.

---

## 14. Closeout

**Stage:** 31 — Debugging (DAP)

**Configuration module:** `lua/plugins/dap.lua`

**Closeout tag:** `debugging`

**Current status:** Core implementation validated; additional integrations and cross-platform validation outstanding.

The existing DAP architecture is retained.

The current implementation successfully provides:

- Shared DAP initialization.
- Centralized LLDB and OSV adapter registration.
- Independent C and C++ language directories and DAP configurations.
- Neovim Lua debugging.
- DAP UI and virtual-text integration.
- Centralized debugging keymaps.
- Successful interactive validation of all nine recorded tests.

Remaining work concerns additional language integrations, external dependency documentation, automated regression coverage, and platform validation.

No additional plugin evaluation or premature architectural restructuring is required.