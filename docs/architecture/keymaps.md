# Keymaps

## Purpose

This document is the user-facing reference for the keymaps and interactive workflows provided by `nvim-config`.

The implementation is centralized in `lua/config/keymaps.lua`. Custom mappings should include a meaningful `desc` field so their purpose can be inspected through Neovim's mapping-discovery features.

The project follows a **native-first, selective-plugin approach**. Neovim's built-in capabilities take priority; plugins are used only when they provide a justified benefit beyond the native workflow.

> **Minimum installation. Compose the rest.**

This document describes the intended user-facing behavior. The implementation in `lua/config/keymaps.lua` remains authoritative if a mapping or description changes.

## Leader Keys

The leader keys provide the prefix for custom workflows.

| Key          | Value     |
| ------------ | --------- |
| Leader       | `<Space>` |
| Local leader | `\`       |

Use `:map`, `:nmap`, `:xmap`, `:imap`, or `:verbose map` to inspect registered mappings. Descriptions can also be inspected through Neovim's mapping-discovery interfaces.

## Mapping Scope

Mappings are registered according to the workflow they serve.

| Scope           | Purpose                                                                                   |
| --------------- | ----------------------------------------------------------------------------------------- |
| Global          | General editing, window, buffer, tab, terminal, and navigation operations.                |
| Buffer-local    | Actions that apply only to a particular buffer, filetype, or attached integration.        |
| Plugin-specific | Actions supplied by an installed plugin and registered through the central keymap module. |

Language-specific mappings intentionally reuse some key sequences. Their buffer-local scope ensures that the active filetype determines the action.

Plugin-dependent mappings are available only when the corresponding plugin or integration is loaded and applicable.

## General Editing and Navigation

### Windows and splits

Neovim's native window-management capabilities provide the foundation for window navigation and layout management.

| Mapping      | Description            | Action                                  |
| ------------ | ---------------------- | --------------------------------------- |
| `<C-h>`      | Navigate left          | Move to the window on the left.         |
| `<C-j>`      | Navigate down          | Move to the window below.               |
| `<C-k>`      | Navigate up            | Move to the window above.               |
| `<C-l>`      | Navigate right         | Move to the window on the right.        |
| `<C-Up>`     | Increase window height | Resize the current window vertically.   |
| `<C-Down>`   | Decrease window height | Resize the current window vertically.   |
| `<C-Left>`   | Decrease window width  | Resize the current window horizontally. |
| `<C-Right>`  | Increase window width  | Resize the current window horizontally. |
| `<leader>sv` | Split vertically       | Create a vertical split.                |
| `<leader>sh` | Split horizontally     | Create a horizontal split.              |
| `<leader>se` | Equalize splits        | Equalize the dimensions of windows.     |
| `<leader>sx` | Close split            | Close the current window.               |

### Saving and buffers

| Mapping      | Description      | Action                                                                |
| ------------ | ---------------- | --------------------------------------------------------------------- |
| `<C-s>`      | Save             | Save the current file. Available in normal, insert, and visual modes. |
| `<leader>bd` | Buffer: Delete   | Delete the current buffer.                                            |
| `<S-h>`      | Buffer: Previous | Switch to the previous buffer.                                        |
| `<S-l>`      | Buffer: Next     | Switch to the next buffer.                                            |

### Tabs

| Mapping      | Description  | Action                 |
| ------------ | ------------ | ---------------------- |
| `<leader>1`  | Tab: Go to 1 | Switch to tab 1.       |
| `<leader>2`  | Tab: Go to 2 | Switch to tab 2.       |
| `<leader>3`  | Tab: Go to 3 | Switch to tab 3.       |
| `<leader>4`  | Tab: Go to 4 | Switch to tab 4.       |
| `<leader>5`  | Tab: Go to 5 | Switch to tab 5.       |
| `<leader>tn` | Tab: New     | Create a new tab.      |
| `<leader>tc` | Tab: Close   | Close the current tab. |

### Search and navigation

| Mapping      | Description              | Action                                                  |
| ------------ | ------------------------ | ------------------------------------------------------- |
| `<Esc>`      | Search: Clear highlights | Clear search highlighting.                              |
| `<leader>nh` | Search: Clear highlights | Clear search highlighting explicitly.                   |
| `j`          | Move down                | Move by display line when line wrapping is enabled.     |
| `k`          | Move up                  | Move by display line when line wrapping is enabled.     |
| `<C-d>`      | Scroll down              | Scroll down and center the cursor.                      |
| `<C-u>`      | Scroll up                | Scroll up and center the cursor.                        |
| `n`          | Search: Next             | Move to the next search result and center the view.     |
| `N`          | Search: Previous         | Move to the previous search result and center the view. |

The wrapped-line mappings preserve expected navigation behavior when a line occupies multiple display rows.

### Editing operations

| Mapping            | Description         | Action                                                          |
| ------------------ | ------------------- | --------------------------------------------------------------- |
| `jk`               | Better Escape       | Leave insert mode using the configured escape sequence.         |
| `y`                | Yank                | Yank text through the configured Yanky integration.             |
| `p`                | Put after           | Put text using Yanky's configured behavior.                     |
| `P`                | Put before          | Put text using Yanky's configured behavior.                     |
| `p` in visual mode | Replace selection   | Replace the selection without overwriting the unnamed register. |
| `J` in visual mode | Move selection down | Move the selected lines down.                                   |
| `K` in visual mode | Move selection up   | Move the selected lines up.                                     |
| `<` in visual mode | Indent              | Indent the selected lines.                                      |
| `>` in visual mode | Dedent              | Dedent the selected lines.                                      |
| `<leader>e`        | End of line         | Move to the end of the line.                                    |

The `jk` escape mapping and Yanky operations depend on their configured plugin integrations. Native editing behavior remains available where those integrations are not loaded.

## Terminal Workflows

Terminal management uses Neovim's built-in terminal support.

| Mapping                  | Description               | Action                                 |
| ------------------------ | ------------------------- | -------------------------------------- |
| `<leader>tt`             | Terminal: Open            | Open a terminal in a bottom split.     |
| `<leader>tv`             | Terminal: Vertical        | Open a terminal in a vertical split.   |
| `<leader>th`             | Terminal: Horizontal      | Open a terminal in a horizontal split. |
| `<Esc>` in terminal mode | Terminal: Exit input mode | Leave terminal input mode.             |
| `<A-h>` in terminal mode | Terminal: Navigate left   | Move to the window on the left.        |
| `<A-j>` in terminal mode | Terminal: Navigate down   | Move to the window below.              |
| `<A-k>` in terminal mode | Terminal: Navigate up     | Move to the window above.              |
| `<A-l>` in terminal mode | Terminal: Navigate right  | Move to the window on the right.       |
| `<leader>tq`             | Terminal: Close           | Close the current terminal window.     |

The terminal-close mapping checks the current buffer type before closing the window. If the current buffer is not a terminal, it displays a warning and leaves the window open.

This guard prevents the mapping from accidentally closing an ordinary editing window.

## Formatting and Code Actions

### Shared formatting

Formatting is exposed through a shared mapping rather than separate language-specific formatting mappings.

| Mapping      | Description           | Action                                                            |
| ------------ | --------------------- | ----------------------------------------------------------------- |
| `<leader>cf` | Format: Format buffer | Invoke the configured formatting workflow for the current buffer. |

Language integrations provide formatter configuration and metadata. They should not register duplicate formatting mappings.

Format-on-save is disabled by default. Formatting remains an explicit user action.

### LSP workflows

Shared LSP mappings are registered when an LSP client attaches to a buffer.

| Mapping      | Description               | Action                                                    |
| ------------ | ------------------------- | --------------------------------------------------------- |
| `gd`         | LSP: Go to definition     | Navigate to the symbol definition.                        |
| `gD`         | LSP: Go to declaration    | Navigate to the symbol declaration.                       |
| `<leader>ck` | LSP: Signature help       | Request signature help from the attached language server. |
| `<leader>ca` | LSP: Code action          | Request available code actions.                           |
| `<leader>cd` | LSP: Diagnostics float    | Show diagnostic information.                              |
| `<leader>cq` | LSP: Diagnostics quickfix | Populate the quickfix list with diagnostics.              |
| `<leader>rn` | LSP: Rename               | Rename the symbol under the cursor.                       |

These mappings are buffer-local where they depend on an attached language server. They are not substitutes for language-specific build, test, or execution commands.

## Git Workflows

### Gitsigns

Git hunk mappings are registered through the central keymap module when Gitsigns attaches to a buffer.

| Mapping       | Description       | Action                                           |
| ------------- | ----------------- | ------------------------------------------------ |
| `<leader>ghs` | Git: Stage hunk   | Stage the hunk under the cursor.                 |
| `<leader>ghr` | Git: Reset hunk   | Reset the hunk under the cursor.                 |
| `<leader>ghp` | Git: Preview hunk | Preview the hunk under the cursor.               |
| `<leader>ghb` | Git: Blame line   | Show Git blame information for the current line. |
| `<leader>ghd` | Git: Diff buffer  | Show the buffer's Git diff.                      |

These mappings require Gitsigns to be installed and attached to the current buffer. Their usefulness depends on the buffer being associated with a Git repository and having relevant Git changes.

### Diffview and Git conflicts

The central keymap module also provides workflows for Diffview and Git conflict management.

These operations are separate from Gitsigns hunk actions:

- Diffview provides repository and file-diff views.
- GitConflict provides actions for navigating and resolving conflict regions.

The mappings are plugin-dependent and should be used only when the corresponding integration is available.

### GitHub workflows

Octo provides GitHub-related workflows through the central keymap module, including:

- Issues
- Pull requests
- Discussions
- Notifications
- GitHub search

These workflows require the Octo integration and its external GitHub authentication requirements. They are not native Git commands.

## Project Navigation

Project navigation is provided by the configured project integration.

Project detection and navigation are explicit. Automatic directory changes are disabled, so detecting a project does not implicitly change Neovim's working directory.

Use the configured `:Project` command for project selection.

Project-root detection is not a single global policy shared by every integration. Language workflows may use their own root markers when that behavior is necessary. For example, CMake operations detect a CMake project root, while Python workflows use Python project markers.

## Session Management

Session management is provided by `mini.sessions`, using the existing shared `mini.nvim` installation.

Session operations are explicit. Automatic session reads and writes are disabled.

| Mapping      | Description      | Action                                              |
| ------------ | ---------------- | --------------------------------------------------- |
| `<leader>qs` | Session: Restore | Select and restore a saved session.                 |
| `<leader>qw` | Session: Save    | Select a session name and save the current session. |
| `<leader>qd` | Session: Delete  | Select and delete a saved session.                  |

The configured session filename is `Session.vim`. The selection interface allows the user to choose the session to operate on.

Review the selected operation and session before confirming it. The configuration does not force session reads, writes, or deletions.

## Search and Picker Workflows

Snacks Picker and fzf-lua are independent integrations. Their configuration and workflows should remain separate.

### Snacks Picker

Snacks provides picker-based workflows, including access to yank history.

| Mapping      | Description  | Action                                   |
| ------------ | ------------ | ---------------------------------------- |
| `<leader>ry` | Yank history | Open the configured yank-history picker. |

### fzf-lua

fzf-lua retains its own picker configuration and resume workflow.

| Mapping      | Description | Action                                        |
| ------------ | ----------- | --------------------------------------------- |
| `<leader>pr` | Resume      | Resume the previous fzf-lua picker operation. |

Do not repurpose `<leader>pr` as a project-navigation mapping. Project navigation and picker resumption are separate workflows.

## Language-Specific Workflows

Language mappings are registered through the central keymap module and are buffer-local to their respective filetypes.

Shared mappings such as formatting and LSP actions remain independent of these language workflows.

### C and C++

C and C++ use their language integration with shared CMake and clangd infrastructure.

| Mapping      | Description                 | Action                                                           |
| ------------ | --------------------------- | ---------------------------------------------------------------- |
| `<leader>cb` | C/C++: Build                | Run the CMake build for the detected project.                    |
| `<leader>cr` | C/C++: Run                  | Prompt for an executable and run it in a terminal.               |
| `<leader>ch` | C/C++: Switch header/source | Ask clangd to switch between the current source and header file. |

#### CMake build

`<leader>cb` invokes the shared CMake build workflow.

The workflow:

- Detects the outermost ancestor containing `CMakeLists.txt`.
- Uses the project's `build/` directory.
- Runs `cmake --build` from the detected project root.
- Reports build failures.
- Displays parsed compiler diagnostics in the quickfix list when available.

CMake configuration is explicit. If the build directory does not exist, configure the project first:

```powershell
cmake -S . -B build
```

The mapping does not silently configure or regenerate a project.

#### CMake run

`<leader>cr` prompts for an executable path.

The workflow resolves relative paths against the CMake project root, validates the selected executable, and launches it in a terminal split.

It does not assume a fixed executable name or automatically select an arbitrary build output.

#### Header and source navigation

`<leader>ch` invokes clangd's `textDocument/switchSourceHeader` extension.

The workflow checks for an attached clangd client and handles unsupported requests, request errors, and cases where no matching file is available.

### Rust

Rust mappings are buffer-local to Rust buffers.

| Mapping      | Description | Action                         |
| ------------ | ----------- | ------------------------------ |
| `<leader>cb` | Rust: Build | Run the Cargo build workflow.  |
| `<leader>cr` | Rust: Run   | Run the current Cargo project. |
| `<leader>ct` | Rust: Test  | Run the Cargo test workflow.   |
| `<leader>cc` | Rust: Check | Run the Cargo check workflow.  |

These mappings are provided by the Rust language integration. They do not replace shared LSP or formatting actions.

### Python

Python mappings are buffer-local to Python buffers.

| Mapping      | Description        | Action                                                 |
| ------------ | ------------------ | ------------------------------------------------------ |
| `<leader>cr` | Python: Run file   | Run the current Python file.                           |
| `<leader>ct` | Python: Run tests  | Run `python -m pytest` from the detected project root. |
| `<leader>cc` | Python: Type check | Run `ty check .` from the detected project root.       |
| `<leader>cl` | Python: Lint file  | Run Ruff against the current file.                     |

#### Interpreter resolution

The run-file and test mappings resolve the Python interpreter in this order:

1. Project `.venv`.
2. Active environment from `VIRTUAL_ENV`.
3. System Python.

On Windows, the project interpreter is resolved from `.venv\Scripts\python.exe`. On Unix-like systems, the expected path is `.venv/bin/python`.

If neither a project environment nor an active environment is available, the workflow falls back to the system Python executable and reports that fallback.

#### Project-root detection

The Python workflow detects the project root using these markers:

- `pyproject.toml`
- `pytest.ini`
- `tox.ini`
- `setup.cfg`
- `setup.py`
- `requirements.txt`
- `Pipfile`
- `uv.lock`
- `poetry.lock`
- `.git`

The nearest ancestor matching a marker is used. If no marker is found, the current file's directory is used.

This root detection belongs to the Python keymap workflow. It does not replace or modify root-detection policies used by language servers or other project integrations.

#### Type checking and linting

`<leader>cc` runs `ty check .` from the detected Python project root.

`<leader>cl` runs Ruff against the current file.

Ty and Ruff are resolved independently through `PATH`. These mappings do not invoke `uv run` or automatically install tools. If either executable is installed only inside a project environment, its executable directory must be available through Neovim's `PATH`.

#### Terminal execution

Python run and test workflows execute in a terminal split using the detected project root as the working directory.

They do not change Neovim's global working directory.

### Lua

Lua mappings are buffer-local to Lua buffers.

| Mapping      | Description     | Action                                                          |
| ------------ | --------------- | --------------------------------------------------------------- |
| `<leader>cr` | Lua: Run file   | Execute the saved Lua file using `:luafile %`.                  |
| `<leader>cb` | Lua: Run buffer | Execute the current buffer contents, including unsaved changes. |
| `<leader>ct` | Lua: Run tests  | Execute the project's Busted test suite.                        |

#### File execution

`<leader>cr` runs the current saved Lua file using Neovim's native `:luafile %` command.

The mapping executes the file from disk. Save changes first if the latest buffer contents should be executed.

#### Buffer execution

`<leader>cb` executes the current buffer contents directly using Lua's `load()` and `pcall()` functions.

Unlike file execution, this workflow does not require the buffer to be saved. It executes the in-memory buffer contents, including unsaved changes.

Compilation and runtime errors are reported through Neovim notifications.

#### Busted tests

`<leader>ct` runs Busted from the detected Lua project root.

The workflow:

- Checks whether the `busted` executable is available through `PATH`.
- Resolves the project root using `.busted`, `.git`, or `spec` markers.
- Runs Busted asynchronously through `vim.system()`.
- Displays standard output, standard error, and the process exit code in a bottom split.
- Reports whether the test run passed or failed.

The completion callback schedules Neovim UI operations through `vim.schedule()` to avoid invoking editor APIs from a fast event context.

Busted uses the conventional `spec/` directory and `*_spec.lua` filename pattern unless the project provides its own Busted configuration. A project without discoverable tests reports a test-discovery error rather than a successful test run.

#### Busted dependency

Busted is an optional external development dependency. It is not a Neovim plugin and is not installed automatically.

Install it separately with LuaRocks:

```powershell
luarocks install busted
```

Verify availability with:

```powershell
busted --version
```

The Busted executable must be available through Neovim's `PATH`.

Documentation: [Busted](https://lunarmodules.github.io/busted/).

### Go

Go mappings are buffer-local to Go buffers.

The Go workflow detects a module or workspace using `go env GOMOD GOWORK` and runs Go commands from the detected project context.

The central keymap module provides workflows for:

- Running the current package.
- Building the project.
- Running tests.
- Running lint checks.
- Running `go vet`.

Command output is handled asynchronously and displayed in an output buffer. These workflows do not require changing Neovim's global working directory.

### Markdown

Markdown mappings are buffer-local to Markdown buffers.

The Markdown workflow provides:

- Rendered preview.
- Preview in a tab.
- Preview/demo workflow.
- Markdown linting.
- Table-of-contents generation.
- Clearing Markdown diagnostics.
- Mermaid rendering.

These operations depend on the configured Markdown integration and any required external executables. They do not replace ordinary Markdown editing or Neovim's native text operations.

### JavaScript and TypeScript

JavaScript and TypeScript mappings are buffer-local to their respective buffers.

| Mapping      | Description                        | Action                                         |
| ------------ | ---------------------------------- | ---------------------------------------------- |
| `<leader>cR` | JavaScript: Run development script | Run the configured development script.         |
| `<leader>ct` | JavaScript: Test                   | Run the configured test script.                |
| `<leader>cb` | JavaScript: Build                  | Run the configured build script.               |
| `<leader>cl` | JavaScript: Lint                   | Run the configured lint script.                |
| `<leader>cc` | JavaScript: Check                  | Run the configured type-check or check script. |

#### Package-manager detection

The workflow detects the package manager using the package's `packageManager` field or available lockfiles.

Supported package managers include:

- npm
- pnpm
- Yarn
- Bun

The workflow uses the detected package manager to execute supported scripts.

#### Script validation

Only allowlisted scripts are exposed by the workflow:

- `dev`
- `start`
- `test`
- `build`
- `lint`
- `typecheck`
- `check`

The workflow does not execute arbitrary package scripts through an unrestricted mapping.

On Windows, terminal execution accounts for the configured `cmd.exe` handling. Commands run in the detected project context and do not change Neovim's global working directory.

## Plugin Workflows

Plugin mappings are registered through the central keymap module. Plugin setup and mapping registration remain separate responsibilities.

### Trouble

Trouble provides structured views for diagnostics and code navigation.

The configured workflows include:

- Diagnostics.
- Symbols.
- LSP references and related information.
- Location list.
- Quickfix list.
- TODO items.

These mappings require Trouble to be installed and configured.

### Harpoon

Harpoon provides quick navigation between selected files.

Its mappings are registered centrally and are available when the Harpoon integration is loaded.

### Bufferline

Bufferline provides buffer-oriented navigation and management.

The configured workflows include:

| Mapping      | Description              | Action                                       |
| ------------ | ------------------------ | -------------------------------------------- |
| `<leader>bn` | Bufferline: Next         | Move to the next buffer.                     |
| `<leader>bp` | Bufferline: Previous     | Move to the previous buffer.                 |
| `<leader>bc` | Bufferline: Close        | Close the current buffer.                    |
| `<leader>bC` | Bufferline: Close others | Close buffers other than the current buffer. |
| `<leader>b1` | Bufferline: Go to 1      | Select buffer 1.                             |
| `<leader>b2` | Bufferline: Go to 2      | Select buffer 2.                             |
| `<leader>b3` | Bufferline: Go to 3      | Select buffer 3.                             |
| `<leader>b4` | Bufferline: Go to 4      | Select buffer 4.                             |

### Zen Mode

Zen Mode provides a focused editing layout.

| Mapping      | Description | Action           |
| ------------ | ----------- | ---------------- |
| `<leader>zt` | Zen: Toggle | Toggle Zen Mode. |
| `<leader>zq` | Zen: Close  | Close Zen Mode.  |

### Noice

Noice provides an enhanced interface for messages, command-line interactions, and notifications.

Its mappings are registered centrally and remain dependent on the Noice integration.

### Illuminate

Illuminate provides symbol-reference highlighting and navigation.

Its mappings are registered centrally and are available when the integration is loaded.

### Neotest

Neotest provides test discovery and execution workflows.

The configured mappings cover:

- Opening the test action group.
- Attaching or running tests for the current file.
- Running the nearest test.
- Running the last test.
- Running the full test suite.
- Opening the test summary.
- Opening test output.
- Opening the test panel.
- Stopping a test run.
- Toggling test watching.

These workflows depend on Neotest and the relevant language adapters. Test execution also requires the language's test tools and project configuration.

### Debug Adapter Protocol

DAP mappings are grouped under `<leader>d` and registered through the central keymap module.

| Mapping      | Description                 | Action                                        |
| ------------ | --------------------------- | --------------------------------------------- |
| `<leader>db` | DAP: Toggle breakpoint      | Toggle a breakpoint at the current line.      |
| `<leader>dB` | DAP: Conditional breakpoint | Configure a conditional breakpoint.           |
| `<leader>dc` | DAP: Continue               | Continue execution.                           |
| `<leader>dC` | DAP: Run to cursor          | Continue execution until the cursor location. |
| `<leader>dg` | DAP: Go to line             | Move execution to the current line.           |
| `<leader>di` | DAP: Step into              | Step into the current function.               |
| `<leader>do` | DAP: Step over              | Step over the current line.                   |
| `<leader>dO` | DAP: Step out               | Step out of the current function.             |
| `<leader>dP` | DAP: Pause                  | Pause the running program.                    |
| `<leader>dl` | DAP: Run last               | Run the last debug configuration.             |
| `<leader>dr` | DAP: REPL                   | Open the DAP REPL.                            |
| `<leader>ds` | DAP: Session                | Show the DAP session workflow.                |
| `<leader>dt` | DAP: Terminate              | Terminate the current debug session.          |
| `<leader>du` | DAP: UI                     | Toggle the DAP UI.                            |
| `<leader>dw` | DAP: Hover                  | Show the value under the cursor.              |
| `<leader>de` | DAP: Evaluate               | Evaluate the selected expression or value.    |

DAP operations require the debugger integration, a suitable adapter, and a valid debug configuration. The mappings do not install or configure external debuggers automatically.

## Language Mapping Isolation

Some mappings intentionally share key sequences across languages.

| Mapping      | C/C++       | Rust        | Python           | Lua              |
| ------------ | ----------- | ----------- | ---------------- | ---------------- |
| `<leader>cb` | CMake build | Cargo build | —                | Run Lua buffer   |
| `<leader>cr` | CMake run   | Cargo run   | Run current file | Run Lua file     |
| `<leader>ct` | —           | Cargo test  | Run pytest       | Run Busted tests |
| `<leader>cc` | —           | Cargo check | Run Ty           | —                |
| `<leader>cl` | —           | —           | Run Ruff         | —                |

This overlap is intentional. The mappings are buffer-local and registered for their respective filetypes, so the active language determines the action.

Go, Markdown, and JavaScript/TypeScript also have buffer-local workflows. They remain isolated from the mappings registered for other filetypes.

Do not make language-specific workflows global or register unrelated language actions on the same buffer.

## Optional External Workflows

Some workflows depend on external executables rather than Neovim plugins.

### Lazygit

Lazygit is an optional external executable, not a Neovim plugin. The configuration must not assume it is installed.

Any mapping that launches Lazygit must check whether the executable is available before attempting to launch it. If it is unavailable, the workflow should display a clear warning rather than fail silently.

### Language and development tools

Language workflows may depend on external tools such as:

- CMake and a supported compiler toolchain.
- Cargo and the Rust toolchain.
- Python and the selected project interpreter.
- pytest, Ty, and Ruff.
- LuaRocks and Busted.
- Go and any configured lint tools.
- JavaScript or TypeScript runtimes and package managers.
- Markdown rendering and linting tools.
- Debug adapters used by DAP.

These tools are managed separately from Neovim plugin installation. Refer to `docs/dependencies.md` for the project's dependency policy.

## Mapping Conventions

- Keep user-facing mappings centralized in `lua/config/keymaps.lua`.
- Give custom mappings a meaningful `desc` field.
- Use buffer-local mappings for workflows specific to a buffer, filetype, or plugin attachment.
- Keep language-specific mappings isolated by filetype.
- Preserve intentional mapping overlaps only when buffer-local scope makes the behavior unambiguous.
- Keep shared LSP and formatting mappings separate from language-specific workflows.
- Keep plugin configuration and mapping registration separate where practical.
- Do not duplicate plugin installation or setup merely to register a mapping.
- Keep Snacks Picker and fzf-lua configuration independent.
- Check for optional external executables before invoking them.
- Prefer explicit actions over unexpected automatic changes, particularly for session and build workflows.
- Avoid introducing mappings that duplicate an existing native workflow without a justified benefit.
- Update this document whenever a user-facing mapping is added, removed, or renamed.

## Verification

This document is the mapping reference; it does not replace interactive testing.

Use `docs/Keymap-test.md` for interactive keymap and workflow testing procedures. That document records validation steps and observed behavior, while this document describes the intended user-facing mappings.

Check the implementation in `lua/config/keymaps.lua` and relevant registration logic in `lua/config/autocmds.lua` whenever mappings or filetype registrations change.

At minimum, verify:

- Global mappings are registered in their intended modes.
- Buffer-local mappings are created only for the applicable buffer or integration.
- Mapping descriptions are present and meaningful.
- Window, split, buffer, and tab operations behave as documented.
- Wrapped-line navigation and centered scrolling behave as expected.
- `<leader>tq` closes terminal windows but does not close ordinary editing windows.
- Shared LSP and formatting mappings remain independent of language-specific workflows.
- Gitsigns mappings are available when Gitsigns attaches to a Git buffer.
- Session operations remain explicit and do not trigger unexpected automatic reads or writes.
- Snacks Picker and fzf-lua retain independent workflows.
- C/C++ mappings work inside a configured CMake project.
- Rust mappings work inside a Cargo project.
- Python mappings work with and without a project virtual environment.
- Lua file execution uses the saved file.
- Lua buffer execution includes unsaved changes.
- Busted execution reports output and the process exit code without fast-event callback errors.
- Go workflows run from the detected module or workspace context.
- Markdown workflows behave as expected with their required integrations.
- JavaScript and TypeScript workflows detect the correct package manager and execute only supported scripts.
- Plugin-specific mappings are available only when their integrations are loaded.
- Optional external tools produce clear warnings when unavailable.

Automated tests can validate mapping registration, buffer scope, and selected workflow behavior. Interactive tests remain necessary to verify the complete user experience.
