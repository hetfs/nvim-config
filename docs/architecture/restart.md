# Restart and Session Workflow

## 1. Overview

The `lua/config/restart.lua` module provides lightweight workflow helpers for restarting Neovim, resuming a saved session, and rerunning the most recent Ex command.

The implementation follows the configuration's native-first and modular architecture:

- `lua/config/restart.lua` implements the workflow functions.
- `lua/config/keymaps.lua` owns all related keybindings.
- Neovim provides native restart, command-history, notification, and confirmation APIs.
- `mini.sessions` provides session restoration.

The module does not implement a custom keybinding system, session manager, command-history store, or configuration reload mechanism.

## 2. Design Principles

### 2.1 Functions-only module

The module exposes workflow functions through a Lua table.

It does not:

- Register keymaps.
- Create autocommands.
- Initialize a session manager.
- Modify the configuration startup sequence.

This keeps workflow implementation separate from user interaction and ensures that keybindings remain centralized in `lua/config/keymaps.lua`.

### 2.2 Native Neovim functionality

The module uses Neovim's built-in APIs wherever possible.

| Operation | Implementation |
|---|---|
| Restart | Native `:restart` command |
| Resume session | `mini.sessions` |
| Retrieve last command | `vim.fn.histget()` |
| Execute command | `vim.cmd()` |
| Notifications | `vim.notify()` |
| Confirmation | `vim.ui.select()` |

No additional plugin is introduced for these operations.

### 2.3 Explicit user interaction

Operations that can significantly change editor state should remain predictable.

- Restart delegates to Neovim's native restart behavior.
- Session restoration delegates to `mini.sessions`.
- Rerunning an Ex command requires explicit confirmation.

The module should not silently execute a previous command or introduce a separate configuration-reload mechanism.

## 3. Module Location

```text
lua/
└── config/
    ├── keymaps.lua
    └── restart.lua
```

The restart module is loaded by the centralized keymap configuration.

No separate startup module or additional `init.lua` entry is required.

## 4. Public API

The module exposes three functions.

### 4.1 `restart()`

Restarts the current Neovim instance using the native `:restart` command.

```lua
require("config.restart").restart()
```

The function delegates restart behavior to Neovim instead of implementing a custom shutdown and startup sequence.

If command execution raises an error, the module reports it through `vim.notify()`.

Modified buffers remain subject to Neovim's normal restart and write-protection behavior. The helper does not implement its own buffer-saving policy.

### 4.2 `resume()`

Restores a saved session through `mini.sessions`.

```lua
require("config.restart").resume()
```

The function loads `mini.sessions` when needed and invokes its `read()` function.

If the module cannot be loaded or session restoration raises an error, the user receives an error notification.

Session restoration depends on:

- `mini.sessions` being installed.
- Its configuration being available.
- A suitable session file being present.
- The session being readable by the installed implementation.

The helper delegates session semantics to `mini.sessions`; it does not implement its own session discovery or restoration logic.

### 4.3 `rerun_last_command()`

Retrieves the most recent Ex command from Neovim's command history and asks the user to confirm its execution.

```lua
require("config.restart").rerun_last_command()
```

The command is retrieved using:

```lua
local command = vim.fn.histget(":", -1)
```

The confirmation dialog presents two choices:

- **Run:** Execute the retrieved command.
- **Cancel:** Exit without executing it.

The selected command is executed using:

```lua
vim.cmd(command)
```

If no previous Ex command is available, the module displays a warning notification.

The confirmation step reduces accidental execution of commands that may modify buffers, files, or editor state.

Command execution remains subject to Neovim's normal command semantics and permissions.

## 5. Keybindings

All restart workflow keybindings are registered in `lua/config/keymaps.lua`.

| Mapping | Action | Description |
|---|---|---|
| `<leader>R` | Keymap group | Restart workflow |
| `<leader>Rr` | `restart()` | Restart Neovim |
| `<leader>Rs` | `resume()` | Resume a saved session |
| `<leader>Rl` | `rerun_last_command()` | Rerun the last Ex command |

The `<leader>R` mapping is registered as `<Nop>` to establish a which-key group.

Uppercase `R` keeps these mappings separate from the existing lowercase `<leader>r*` mappings.

### 5.1 Keymap integration

Add the following section to `lua/config/keymaps.lua` before its final `return M` statement:

```lua
-- ============================================================
-- Restart / Resume / Rerun
-- ============================================================

local restart = require("config.restart")

map("n", "<leader>R", "<Nop>", {
  desc = "+restart",
})

map("n", "<leader>Rr", restart.restart, {
  desc = "Restart: Restart Neovim",
})

map("n", "<leader>Rs", restart.resume, {
  desc = "Restart: Resume session",
})

map("n", "<leader>Rl", restart.rerun_last_command, {
  desc = "Restart: Rerun last Ex command",
})
```

This example assumes `map` is the existing local reference to `vim.keymap.set`.

If that helper is not available in the relevant scope, use `vim.keymap.set` directly.

The keymap module remains the only owner of these mappings.

## 6. Error Handling

Operations that can fail should use protected calls where appropriate.

| Operation | Failure condition | Expected behavior |
|---|---|---|
| Restart | Native restart command raises an error | Error notification |
| Resume | `mini.sessions` cannot be loaded | Error notification |
| Resume | Session restoration raises an error | Error notification |
| Rerun | No previous Ex command exists | Warning notification |
| Rerun | Command execution raises an error | Error notification |

Notifications use the `Restart` title to identify their source.

Errors should be reported without silently swallowing failures or attempting unrelated recovery operations.

## 7. Validation

Validation covers module loading, exported functions, keymap registration, and interactive behavior.

### 7.1 Module validation

Run the following command inside Neovim:

```vim
:lua local m = require("config.restart"); assert(type(m.restart) == "function"); assert(type(m.resume) == "function"); assert(type(m.rerun_last_command) == "function")
```

The command verifies that the module loads and exposes its expected public API.

### 7.2 Keymap validation

Inspect the registered mappings:

```vim
:verbose nmap <leader>R
:verbose nmap <leader>Rr
:verbose nmap <leader>Rs
:verbose nmap <leader>Rl
```

Confirm that each mapping is registered by the centralized keymap configuration.

### 7.3 Functional validation

| Test | Procedure | Expected result |
|---|---|---|
| Restart | Press `<leader>Rr` | Neovim performs a native restart |
| Restart with modified buffer | Modify a buffer and restart | Normal Neovim write-protection behavior applies |
| Resume | Press `<leader>Rs` with a saved session | `mini.sessions` attempts session restoration |
| Resume without a session | Press `<leader>Rs` without a saved session | Behavior follows the installed `mini.sessions` implementation |
| Rerun | Execute `:pwd`, then press `<leader>Rl` | Confirmation appears; selecting Run executes `:pwd` |
| Cancel rerun | Select Cancel | The previous command is not executed |
| Empty command history | Invoke the function without a previous Ex command | Warning notification appears |
| Invalid command | Confirm execution of an invalid Ex command | Error notification appears |

Automated module checks do not replace interactive verification of restart, session restoration, or command confirmation.

## 8. Scope and Limitations

The module intentionally has a narrow scope.

It does not:

- Reload the entire configuration by sourcing `init.lua`.
- Clear `package.loaded` or reload already-loaded Lua modules.
- Replace `mini.sessions` with a custom session manager.
- Maintain a separate command history.
- Execute the last Ex command without confirmation.
- Register keybindings outside `lua/config/keymaps.lua`.
- Implement custom buffer-saving or restart recovery behavior.

A complete configuration restart should use Neovim's native restart functionality.

A partial reload that sources `init.lua` or selectively clears loaded modules may leave existing modules, autocmds, and plugin state inconsistent.

## 9. Compatibility and Dependencies

The module targets Neovim 0.12.0 or later because it uses the native `:restart` command.

Session restoration additionally requires `mini.sessions` to be installed and configured.

The restart and command-history helpers rely on Neovim's native APIs and do not introduce additional plugin dependencies.

## 10. Architectural Direction

The restart workflow follows three responsibility boundaries:

**Workflow implementation**

`lua/config/restart.lua` exposes focused functions for restart, session restoration, and command execution.

**User interaction**

`lua/config/keymaps.lua` owns all related keybindings.

**Underlying functionality**

Neovim provides native restart and command-history functionality, while `mini.sessions` provides session restoration.

This separation prevents workflow helpers from becoming another configuration loader, keymap manager, or session-management implementation.

## 11. Summary

`lua/config/restart.lua` provides three focused workflow operations:

1. Restart Neovim through its native `:restart` command.
2. Resume a saved session through `mini.sessions`.
3. Rerun the last Ex command after explicit confirmation.

The implementation preserves the project's modular architecture, centralizes keybindings, delegates session management to the existing integration, and relies on native Neovim functionality wherever possible.
