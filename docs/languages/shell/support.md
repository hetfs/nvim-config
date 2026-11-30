# Shell Language Support

## Overview

Shell support provides language-server integration, static diagnostics, formatting, and script execution for Bash and POSIX shell files.

The implementation follows the project's native-first architecture: Neovim manages language-server configuration and activation through its native LSP API, while external tools are installed and maintained outside Neovim.

The integration separates language tooling from script execution. The Bash Language Server provides language intelligence and diagnostics, ShellCheck performs static analysis, shfmt handles formatting, and a buffer-local mapping provides script execution.

## Supported filetypes

| Language | File extensions | Neovim filetypes |
|---|---|---|
| POSIX shell | `.sh` | `sh` |
| Bash | `.sh`, `.bash` | `sh`, `bash` |

The `.sh` extension is shared by POSIX shell and Bash scripts. Neovim's filetype detection determines the filetype used by the language pack. A `.bash` file is associated with the `bash` filetype.

Both `sh` and `bash` are supported by the shell language integration.

## Tooling

| Component | Tool | Purpose |
|---|---|---|
| Shell runtime | Bash | Execute shell scripts |
| Language server | Bash Language Server (`bashls`) | Language intelligence and diagnostics |
| Static analysis | ShellCheck | Detect shell scripting issues |
| Formatter | shfmt | Format shell scripts |
| LSP client | Native Neovim LSP | Manage language-server communication |
| Formatting integration | Conform.nvim | Resolve and execute formatters |

### Language server

The Bash Language Server provides:

- Diagnostics and code analysis.
- Document symbols and language intelligence.
- ShellCheck integration.
- LSP-based editor features supported by the server.

The server is configured through `nvim-lspconfig` and activated using Neovim's native LSP API.

ShellCheck is explicitly configured as the diagnostic executable:

```lua
settings = {
  bashIde = {
    shellcheckPath = "shellcheck",
  },
},
```

ShellCheck must be installed and available on `PATH` for the server to use it.

### Formatting

`shfmt` is the formatter for both supported filetypes:

```lua
formatters = {
  sh = { "shfmt" },
  bash = { "shfmt" },
},
```

Formatting preferences are maintained outside the language pack. Project-level formatting rules belong in `.editorconfig`.

The formatter receives the current filename so that it can discover applicable `.editorconfig` settings.

Formatting is invoked explicitly through the project's formatting command. Shell support does not independently enable format-on-save.

## Language pack

**Entry point:** `lua/langs/shell.lua`

The shell language pack declares the supported filetypes, LSP configuration, formatter mappings, and external tool dependencies.

The following illustrates the language pack configuration:

```lua
return {
  name = "shell",

  filetypes = {
    "sh",
    "bash",
  },

  lsp = {
    bashls = {
      cmd = {
        "bash-language-server",
        "start",
      },

      filetypes = {
        "sh",
        "bash",
      },

      settings = {
        bashIde = {
          shellcheckPath = "shellcheck",
        },
      },
    },
  },

  formatters = {
    sh = { "shfmt" },
    bash = { "shfmt" },
  },

  tools = {
    "bash",
    "bash-language-server",
    "shellcheck",
    "shfmt",
  },
}
```

The language pack declares the tools required by the integration. It does not install or update those tools.

## Script execution

The shell integration provides a buffer-local mapping for executing the current shell script.

| Mapping | Description |
|---|---|
| `<leader>cr` | Run shell script |

The mapping is registered by the shell plugin setup function:

```lua
require("plugins.shell").setup()
```

The plugin checks whether the shell language pack is enabled before registering its functionality.

### Mapping behavior

The mapping is registered for supported shell buffers through a `FileType` autocmd.

Its intended execution workflow is:

1. Verify that the current buffer is valid.
2. Check that the buffer has a filename.
3. Save the current buffer before execution.
4. Verify that Bash is available.
5. Open a terminal split at the bottom.
6. Execute the current script using Bash.
7. Report execution failures, including nonzero exit codes.

Bash must be available on `PATH` for script execution.

### Independent validation

The mapping has been tested independently of the complete shell integration.

The following checks have passed:

- Mapping registration in Normal mode.
- Buffer-local mapping registration.
- Mapping description resolves to `Run shell script`.
- Callback registration.
- `<leader>cr` resolves to `<Space>cr`.
- Successful execution of a test Bash script.
- Expected script output appears in the terminal.

The successful execution test used:

```bash
#!/usr/bin/env bash

echo "Shell keymap test"
printf 'Bash version: %s\n' "$BASH_VERSION"
```

Expected output:

```text
Shell keymap test
Bash version: ...
```

Failure-condition testing remains pending.

## External dependencies

External tools are managed independently of Neovim. The language pack declares dependencies but does not install them.

### Required tools

| Tool | Executable | Purpose |
|---|---|---|
| Bash | `bash` | Shell runtime |
| Bash Language Server | `bash-language-server` | Language-server integration |
| ShellCheck | `shellcheck` | Static analysis |
| shfmt | `shfmt` | Formatting |

The Bash Language Server also requires Node.js and npm.

### Windows

On Windows, Git for Windows provides the Bash runtime.

A typical installation provides:

```text
C:\Program Files\Git\bin\bash.exe
```

The Git `bin` directory must be available on `PATH` so Neovim and its child processes can resolve `bash.exe`.

For a standard Git for Windows installation, the directory can be added to the user PATH with:

```powershell
$gitBin = "$env:ProgramFiles\Git\bin"

$userPath = [Environment]::GetEnvironmentVariable(
    "Path",
    "User"
)

$entries = @(
    $userPath -split ';' |
        Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
)

if ($entries -notcontains $gitBin) {
    $updatedPath = (@($entries) + $gitBin) -join ';'

    [Environment]::SetEnvironmentVariable(
        "Path",
        $updatedPath,
        "User"
    )
}
```

Restart the terminal or Neovim process after changing the user PATH.

The project's Windows dependency provisioning entry point is:

```powershell
.\scripts\windows\bootstrap.ps1
```

The Bash dependency module is maintained under:

```text
scripts/windows/09-bash.ps1
```

Use the bootstrap entry point for the project's normal Windows dependency provisioning workflow rather than treating an individual numbered module as an independent installer.

The provisioning workflow installs or verifies external dependencies. It does not install Neovim plugins or modify the Neovim configuration.

### Linux and macOS

Install Bash, the Bash Language Server, ShellCheck, and shfmt through the operating system's package manager or the project's supported external provisioning workflow.

Ensure that the Bash Language Server's Node.js and npm requirements are satisfied.

## Validation

Validate external dependencies independently before testing the Neovim integration.

### 1. Check executable availability

In PowerShell:

```powershell
Get-Command bash -ErrorAction SilentlyContinue
Get-Command bash-language-server -ErrorAction SilentlyContinue
Get-Command shellcheck -ErrorAction SilentlyContinue
Get-Command shfmt -ErrorAction SilentlyContinue
```

Each command should resolve to the expected executable.

### 2. Check Bash

```powershell
bash --version
```

### 3. Check the Bash Language Server

```powershell
bash-language-server --version
```

### 4. Check ShellCheck

```powershell
shellcheck --version
```

### 5. Check shfmt

```powershell
shfmt --version
```

### 6. Validate Neovim LSP integration

Open a supported Bash or shell file and inspect LSP health:

```vim
:checkhealth vim.lsp
```

Check whether the language server is enabled:

```vim
:lua print(vim.lsp.is_enabled("bashls"))
```

Check whether the server is attached to the current buffer:

```vim
:lua print(vim.lsp.get_clients({ bufnr = 0, name = "bashls" })[1] ~= nil)
```

The server should be available and attached when the current buffer uses a supported filetype and the required dependencies are installed.

### 7. Validate diagnostics

Create a temporary Bash file:

```bash
#!/usr/bin/env bash

echo $1
```

ShellCheck should report `SC2086` because the variable expansion is not quoted.

Confirm that the diagnostic appears in Neovim and identifies ShellCheck as its source.

Correct the script:

```bash
#!/usr/bin/env bash

echo "$1"
```

The `SC2086` diagnostic should disappear.

### 8. Validate formatting

Create a shell script with intentionally inconsistent formatting and run:

```vim
:Format
```

Confirm that:

- Conform resolves `shfmt` for the current filetype.
- Formatting completes successfully.
- The resulting buffer follows the applicable formatting rules.

Inspect formatter availability with:

```vim
:ConformInfo
```

The current buffer should report `shfmt` as ready.

### 9. Validate script execution

Open a valid shell script and execute:

```text
<leader>cr
```

Confirm that:

- The current buffer is saved.
- A terminal split opens at the bottom.
- Bash executes the current script.
- The expected output appears in the terminal.

### 10. Validate mapping registration

Open a `.sh` file and confirm its detected filetype:

```vim
:set filetype?
```

Inspect the mapping:

```vim
:verbose nmap <leader>cr
```

Inspect its mapping metadata:

```vim
:lua vim.print(vim.fn.maparg("<leader>cr", "n", false, true))
```

Expected properties:

| Property | Expected value |
|---|---|
| Mode | `n` |
| Buffer | `1` when inspected in the test buffer |
| Description | `Run shell script` |
| Callback | Lua function |
| Non-recursive | `1` |

The mapping must be buffer-local and must not appear in unrelated buffers.

### 11. Validate failure conditions

Test the following scenarios independently:

| Test | Expected behavior | Status |
|---|---|---|
| Unsaved changes | Buffer is saved before execution | Pending |
| Unnamed buffer | Warning asks the user to save the script | Pending |
| Bash unavailable | Warning reports that Bash is unavailable | Pending |
| Script exits with code 1 | Warning reports the nonzero exit code | Pending |
| Non-Shell buffer | Mapping is not registered | Pending |

## Design decisions

- Use the Bash Language Server for shell language intelligence.
- Use ShellCheck for static analysis and diagnostics.
- Use shfmt for formatting.
- Use Neovim's native LSP API for server activation.
- Use Conform.nvim for formatter integration.
- Keep external dependency installation outside Neovim.
- Declare external dependencies in the language pack without installing them through the editor.
- Do not use Mason to install or manage external tools.
- Keep formatting preferences in project configuration rather than language-pack defaults.
- Keep format-on-save disabled unless explicitly enabled by the user.
- Register script execution as a buffer-local mapping.
- Keep script execution independent of LSP activation and formatting.

## Validation status

The following integration checks have passed in the Windows development environment:

| Validation | Status |
|---|---|
| Git for Windows Bash runtime | Passed |
| Bash available on `PATH` | Passed |
| Bash Language Server enabled | Passed |
| Bash Language Server attached to buffer | Passed |
| ShellCheck executable | Passed |
| ShellCheck diagnostics through LSP | Passed |
| `SC2086` diagnostic detection | Passed |
| Formatter registry resolution | Passed |
| Conform detects shfmt | Passed |
| Mapping registration | Passed |
| Buffer-local mapping verification | Passed |
| Mapping description and callback | Passed |
| Successful Bash script execution | Passed |
| Unsaved changes handling | Pending |
| Unnamed buffer handling | Pending |
| Missing Bash handling | Pending |
| Nonzero exit-code handling | Pending |
| Non-Shell buffer isolation | Pending |
| Actual shfmt formatting test | Pending |

The shell language pack is integrated with the language registry and editor tooling. Language-server activation, diagnostics, formatter resolution, mapping registration, and successful script execution have been independently verified.

The remaining validation work concerns script-execution failure conditions and an actual formatting test through Conform.nvim.
