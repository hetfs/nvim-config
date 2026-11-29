# Windows Installation and Dependency Provisioning

`nvim-config` requires **Neovim 0.12.0 or later** and is under active development.

Windows installation uses PowerShell 7 and Neovim's standard Windows configuration and runtime-data directories.

The process has two independent responsibilities:

1. **Dependency provisioning:** Install and verify the external tools required by the configuration.
2. **Configuration installation:** Back up the existing Neovim directories, clone `nvim-config`, and activate the configuration manually.

The dependency provisioning system prepares the external environment. It does not clone, install, or activate the Neovim configuration.

## 1. Requirements

### Operating system and runtime

- Windows 10 or later.
- PowerShell 7 or later.
- Neovim 0.12.0 or later.
- Internet connectivity for downloading and installing dependencies.

Git does not need to be installed beforehand. The Windows dependency bootstrap provisions Git as part of its core setup.

### Package management

The modular dependency bootstrap requires WinGet (`winget.exe`) for its supported Windows package installations.

Individual standalone scripts may have additional prerequisites or use different installation mechanisms.

Some installations may require elevated privileges or user confirmation, depending on the package installer and the machine's configuration.

## 2. Install Windows Dependencies

The main dependency bootstrap provisions the standard external tools required by `nvim-config`.

### 2.1 Download and run the bootstrap

Open PowerShell 7 and download the top-level bootstrap from GitHub:

```powershell
$BootstrapUrl = 'https://raw.githubusercontent.com/hetfs/nvim-config/main/bootstrap.ps1'
$BootstrapPath = Join-Path $env:TEMP 'nvim-config-bootstrap.ps1'

Invoke-WebRequest -Uri $BootstrapUrl -OutFile $BootstrapPath
Unblock-File -LiteralPath $BootstrapPath

& $BootstrapPath
```

The top-level `bootstrap.ps1` downloads the Windows dependency scripts into:

```text
%TEMP%\nvim-config-windows\
```

It then executes the dependency orchestrator:

```text
scripts/windows/bootstrap.ps1
```

The downloaded scripts remain available in the temporary directory. You can inspect them or run the bootstrap again without downloading each script separately.

### 2.2 What the bootstrap installs

The orchestrator initializes shared dependency infrastructure and provisions the tools defined by its numbered modules.

These include:

- Neovim and its language providers.
- Node.js and Python runtime support.
- Navigation and search utilities.
- Native compilers and Tree-sitter.
- Lua, Bash, and PowerShell development tools.
- Markdown, MDX, JSON, TOML, YAML, and SQL tooling.
- Additional utilities such as Tectonic, Ghostscript, ImageMagick, Mermaid CLI, and GitHub CLI.

The complete module inventory and responsibilities are described in Section 5.

## 3. Install Additional Standalone Tools

Some development environments and utilities are provided through independent PowerShell scripts. These scripts are not executed by the main dependency orchestrator.

Run them separately when you need their corresponding tools.

Navigate to the downloaded scripts directory:

```powershell
Set-Location (Join-Path $env:TEMP 'nvim-config-windows')
```

### 3.1 Standalone script inventory

| Script | Purpose |
|---|---|
| `ansible.ps1` | Ansible installation and environment setup |
| `chezmoi.ps1` | chezmoi installation and configuration management |
| `c_cpp.ps1` | C and C++ development environment |
| `docker.ps1` | Docker installation and environment setup |
| `go.ps1` | Go programming language installation and setup |
| `lua54.ps1` | Lua 5.4 installation and environment setup |
| `luarocks.ps1` | LuaRocks package manager installation and setup |
| `python.ps1` | Python development tools: uv, ty, Ruff, and pytest |
| `rust.ps1` | Rust toolchain installation and setup |

### 3.2 Running standalone scripts

Run a standalone script directly from the downloaded directory.

For example, install Rust development tools:

```powershell
.\rust.ps1
```

Install C and C++ development tools:

```powershell
.\c_cpp.ps1
```

Install Docker:

```powershell
.\docker.ps1
```

Each standalone script manages its own installation workflow, prerequisites, environment configuration, and verification.

### 3.3 Python development tools

Python runtime provisioning and Python development tooling are separate responsibilities.

The main dependency bootstrap:

- Installs and verifies the Python runtime through `00-core.ps1`.
- Configures the Neovim Python provider through `03-python.ps1`.
- Installs or verifies `pynvim`.

The standalone `python.ps1` installs additional Python development tools:

| Tool | Purpose |
|---|---|
| `uv` | Python project and environment management |
| `ty` | Python language server |
| Ruff | Python linting and formatting |
| `pytest` | Python test runner, installed as an isolated `uv` tool |

Optional parameters:

```powershell
.\python.ps1 -ConfigureTyCompletion
```

Configures PowerShell shell completion for `ty`.

```powershell
.\python.ps1 -Force
```

Reruns the installers and reinstalls the `uv`-managed pytest tool.

The standalone script does not install the Python runtime or configure Neovim's Python provider.

### 3.4 Standalone script notes

- Run standalone scripts from PowerShell 7 or later.
- Some scripts require additional system components or elevated privileges.
- Standalone scripts are independent of the main dependency orchestrator.
- Running a standalone script does not rerun the complete dependency bootstrap.
- Refer to each script's parameters and comments for its supported options and execution requirements.

## 4. Install the Neovim Configuration

Dependency provisioning and configuration installation are separate operations. After provisioning the required dependencies, install the configuration manually.

### 4.1 Back up existing Neovim directories

Before installing the configuration, preserve your existing Neovim files.

**Required — configuration directory**

The standard Windows configuration directory is:

```text
%LOCALAPPDATA%\nvim
```

If it exists, rename it to create a backup:

```powershell
$ConfigPath = Join-Path $env:LOCALAPPDATA 'nvim'
$ConfigBackupPath = Join-Path $env:LOCALAPPDATA 'nvim.bak'

if (Test-Path -LiteralPath $ConfigPath) {
    if (Test-Path -LiteralPath $ConfigBackupPath) {
        throw "Configuration backup already exists: $ConfigBackupPath"
    }

    Rename-Item -LiteralPath $ConfigPath -NewName 'nvim.bak'
}
```

**Optional but recommended — runtime-data directory**

Neovim stores plugins, caches, logs, swap files, undo history, and other runtime data separately from its configuration.

The standard Windows runtime-data directory is:

```text
%LOCALAPPDATA%\nvim-data
```

If you also want to preserve your existing runtime data, rename it:

```powershell
$DataPath = Join-Path $env:LOCALAPPDATA 'nvim-data'
$DataBackupPath = Join-Path $env:LOCALAPPDATA 'nvim-data.bak'

if (Test-Path -LiteralPath $DataPath) {
    if (Test-Path -LiteralPath $DataBackupPath) {
        throw "Runtime-data backup already exists: $DataBackupPath"
    }

    Rename-Item -LiteralPath $DataPath -NewName 'nvim-data.bak'
}
```

These operations rename existing directories rather than copying or deleting their contents.

Do not overwrite existing backups. Inspect them before proceeding, and preserve any personal files you may need.

### 4.2 Clone nvim-config

Clone the repository directly into Neovim's standard configuration directory:

```powershell
git clone https://github.com/hetfs/nvim-config.git "$env:LOCALAPPDATA\nvim"
```

This makes the cloned configuration available at:

```text
%LOCALAPPDATA%\nvim
```

### 4.3 Remove the repository's Git metadata (optional)

By default, the cloned configuration retains the original repository's Git history and remote configuration.

If you prefer to manage the installed configuration independently using your own Git repository, remove the original `.git` directory:

```powershell
Remove-Item -LiteralPath "$env:LOCALAPPDATA\nvim\.git" -Recurse -Force
```

This step is optional. Skip it if you want to retain the original repository history and remote configuration.

### 4.4 Start Neovim

Launch Neovim to load and initialize the configuration:

```powershell
nvim
```

Allow the configuration to initialize its plugins and other runtime components.

## 5. Modular Dependency Bootstrap

The modular bootstrap is the primary provisioning process for the standard Neovim dependency set.

Its entry point is:

```text
scripts/windows/bootstrap.ps1
```

The bootstrap initializes shared infrastructure, loads the required modules, and invokes their initialization functions in a declared order.

### 5.1 Directory structure

All Windows dependency provisioning scripts are maintained in `scripts/windows/`.

```text
scripts/
└── windows/
    ├── 00-core.ps1
    ├── 01-neovim.ps1
    ├── 02-node.ps1
    ├── 03-python.ps1
    ├── 04-navigation.ps1
    ├── 05-search.ps1
    ├── 06-compiler.ps1
    ├── 07-treesitter.ps1
    ├── 08-lua-tools.ps1
    ├── 09-bash.ps1
    ├── 10-powershell.ps1
    ├── 11-markdown-deps.ps1
    ├── 12-mdx.ps1
    ├── 13-jq-lsp.ps1
    ├── 14-json.ps1
    ├── 15-toml.ps1
    ├── 16-yaml.ps1
    ├── 17-sql-tools.ps1
    ├── 18-external.ps1
    ├── bootstrap.ps1
    │
    ├── ansible.ps1
    ├── chezmoi.ps1
    ├── c_cpp.ps1
    ├── docker.ps1
    ├── go.ps1
    ├── lua54.ps1
    ├── luarocks.ps1
    ├── python.ps1
    └── rust.ps1
```

The scripts have two distinct roles:

| Script group | Purpose | Execution |
|---|---|---|
| `bootstrap.ps1` and numbered modules | Provision the standard Neovim dependency set | Orchestrated by `bootstrap.ps1` |
| Standalone scripts | Provision additional tools and development environments | Executed individually |

### 5.2 Core infrastructure

`00-core.ps1` provides the shared infrastructure used by the dependency modules.

Its responsibilities include:

- Initializing and maintaining shared dependency state.
- Providing consistent status messages.
- Executing dependency operations with centralized error handling.
- Discovering installed applications and executable paths.
- Providing shared WinGet installation helpers.
- Managing and refreshing the current process PATH.
- Providing reusable installation and verification functions.
- Installing and verifying foundational dependencies.

The core module must be loaded and initialized before the other dependency modules.

### 5.3 Dependency module inventory

The numbered modules organize dependencies by category and execution order.

| Module | Responsibility | Main dependencies and tools |
|---|---|---|
| `00-core.ps1` | Shared infrastructure and foundational tools | WinGet, Git, Lazygit, cURL, Python, ShellCheck |
| `01-neovim.ps1` | Neovim installation and verification | Neovim |
| `02-node.ps1` | Node.js runtime and Neovim provider | Node.js, npm, `neovim` |
| `03-python.ps1` | Python Neovim provider | Python, pip, `pynvim` |
| `04-navigation.ps1` | Filesystem navigation | fd |
| `05-search.ps1` | Text search and fuzzy finding | ripgrep, fzf |
| `06-compiler.ps1` | Native compilation environment | GCC, G++ |
| `07-treesitter.ps1` | Tree-sitter CLI and compiler prerequisites | Tree-sitter |
| `08-lua-tools.ps1` | Lua formatting | StyLua |
| `09-bash.ps1` | Bash development tools | Git Bash, Bash Language Server, ShellCheck, shfmt |
| `10-powershell.ps1` | PowerShell development tools | PowerShell 7, PowerShell Editor Services, PSScriptAnalyzer |
| `11-markdown-deps.ps1` | Markdown tooling | markdownlint-cli2, markdown-toc |
| `12-mdx.ps1` | MDX development environment | mise, Node.js, dprint, MDX language server |
| `13-jq-lsp.ps1` | jq language support | jq-lsp |
| `14-json.ps1` | JSON and JSONC tooling | Prettier, vscode-langservers-extracted |
| `15-toml.ps1` | TOML language support | Taplo |
| `16-yaml.ps1` | YAML language support | YAML Language Server, Prettier |
| `17-sql-tools.ps1` | SQL development tools | SQL Formatter, SQLS |
| `18-external.ps1` | Additional external utilities | Tectonic, Ghostscript, ImageMagick, Mermaid CLI, GitHub CLI |

Each module exposes an initialization function consumed by the bootstrap.

The module filename and initializer function must match the corresponding entry in the bootstrap inventory. Missing files, duplicate entries, or unavailable initializer functions are treated as bootstrap configuration errors.

### 5.4 Bootstrap execution lifecycle

The bootstrap follows five stages.

**Stage 1 — Initialize core infrastructure**

The bootstrap loads `00-core.ps1` and invokes:

```powershell
Initialize-WinDependCore
```

This initializes the shared state and provisions or verifies foundational dependencies.

**Stage 2 — Validate the module inventory**

The bootstrap checks the declared module definitions, including:

- Required filenames and initializer names.
- Duplicate filenames.
- Duplicate initializer function names.
- Existence of every required module file.

**Stage 3 — Load dependency modules**

The bootstrap dot-sources the modules in the declared order. This makes their functions available in the current PowerShell scope.

**Stage 4 — Initialize dependency modules**

The bootstrap verifies that each expected initializer function exists and then invokes the modules in order.

Each module handles its own dependency installation, verification, and state updates. Shared execution helpers collect failures.

**Stage 5 — Report the result**

The bootstrap reports the final provisioning state and returns an appropriate process exit code.

| Exit code | Meaning |
|---|---|
| `0` | All required bootstrap operations completed successfully |
| `1` | One or more bootstrap operations failed |

## 6. Shared Infrastructure and State

The core module provides reusable functionality to keep individual dependency modules focused on their own tools.

### 6.1 Status reporting

`Write-Status` provides consistent status messages.

```powershell
Write-Status -Level INFO -Message "Checking dependency."
Write-Status -Level OK -Message "Dependency verified."
Write-Status -Level WARN -Message "Optional dependency is unavailable."
Write-Status -Level ERROR -Message "Dependency verification failed."
```

Supported levels:

| Level | Purpose |
|---|---|
| `INFO` | Reports an operation or informational message |
| `OK` | Reports successful completion |
| `WARN` | Reports a non-fatal issue |
| `ERROR` | Reports a failure |

### 6.2 Step execution

`Invoke-Step` provides centralized execution and failure handling.

Example:

```powershell
Invoke-Step -Name "Verify dependency" -Action {
    # Dependency verification logic.
} | Out-Null
```

Modules use this helper to execute operations and record failures in the shared state.

### 6.3 Application discovery

`Get-Application` discovers installed executable commands.

Example:

```powershell
$GitPath = Get-Application -Name "git.exe"
```

The helper returns the executable path as a string, not a command object.

Use the returned value directly. Do not attempt to access a `.Source` property on the returned string.

### 6.4 Package installation

The core module provides shared WinGet installation helpers.

For example:

```powershell
Get-OrInstallCommand `
    -Name "taplo.exe" `
    -PackageId "tamasfe.taplo"
```

These helpers centralize supported package installation, PATH refresh, and installation-state tracking.

Individual modules should reuse the shared helpers where appropriate instead of duplicating package-management logic.

### 6.5 PATH management

The core module provides PATH-related helpers, including:

- `Add-System32ToPath`
- `Update-ProcessPath`

`Update-ProcessPath` refreshes the current process PATH using available machine and user PATH values while avoiding duplicate entries.

Modules that install tools into custom directories may also manage their own PATH entries when necessary.

### 6.6 Shared dependency state

The bootstrap and modules use shared state to exchange installation results and dependency information.

The core state includes:

| Property | Purpose |
|---|---|
| `Initialized` | Indicates whether core initialization succeeded |
| `Failed` | Indicates whether a dependency operation failed |
| `InstalledAnyPackage` | Tracks whether a package was installed |
| `Failures` | Contains recorded failure messages |
| `PythonPath` | Resolved Python executable path |
| `PythonPrefixArgs` | Arguments required to invoke the selected Python interpreter |
| `PythonVersion` | Verified Python version |

Individual modules extend the shared state with properties for their own tools, such as `NodePath`, `NpmPath`, `MdxLanguageServerPath`, `TaploPath`, and `SqlFormatterPath`.

This allows later modules to reuse previously resolved paths and version information.

Because the scripts use strict PowerShell mode, modules must define their state properties before accessing them and handle optional properties explicitly.

## 7. Installation and Verification

The bootstrap supports different installation mechanisms according to how each dependency is distributed.

| Installation mechanism | Purpose | Examples |
|---|---|---|
| WinGet | Windows package installation | Git, Lazygit, ShellCheck, Neovim, ImageMagick, GitHub CLI, Taplo |
| npm | Node.js tools, formatters, and language servers | Bash Language Server, markdownlint-cli2, markdown-toc, Prettier, YAML Language Server, SQL Formatter, Mermaid CLI |
| Python and pip | Python packages and Neovim provider | `pynvim` |
| mise | Managed development tools | Node.js, dprint, MDX language server |
| Go | Go-based development tools | SQLS |
| Direct downloads and installers | Tools distributed through release archives or standalone installers | jq-lsp, Tectonic, Ghostscript, PowerShell Editor Services |

The Python runtime is provisioned through the core infrastructure. The Python provider module configures the Neovim integration and installs or verifies `pynvim`.

The MDX module also supports optional workspace-specific TypeScript configuration. This is separate from its global MDX language server setup.

Some direct-download installations use additional integrity checks. For example, jq-lsp and Ghostscript verify their downloaded files against configured SHA-256 checksums.

### 7.1 Verification policy

A successful installation does not automatically mean that a dependency is ready for use.

Modules verify their tools using executable discovery, version commands, and other tool-specific checks.

Examples:

```powershell
git --version
node --version
npm --version
python --version
nvim --version
stylua --version
taplo --version
```

Depending on the tool, verification may include:

- Confirming that the executable exists.
- Running its version command.
- Comparing the installed version with the expected version.
- Confirming that command resolution points to the expected installation.
- Checking required runtime dependencies.
- Confirming that installation directories or startup scripts exist.

Each module determines whether a missing or incorrectly configured dependency should be reported as a failure or warning.

## 8. Running the Modular Bootstrap Manually

The downloaded scripts can be inspected and the modular bootstrap can be run again without repeating the top-level download process.

From the downloaded Windows scripts directory:

```powershell
Set-Location (Join-Path $env:TEMP 'nvim-config-windows\scripts\windows')

.\bootstrap.ps1
```

Alternatively, run the bootstrap from the repository root:

```powershell
.\scripts\windows\bootstrap.ps1
```

Or explicitly through PowerShell 7:

```powershell
pwsh -File .\scripts\windows\bootstrap.ps1
```

The bootstrap resolves its module paths relative to its own script directory.

Check the exit code when invoking the bootstrap from an automation environment or another PowerShell process:

```powershell
$LASTEXITCODE
```

A successful bootstrap returns `0`; a bootstrap with recorded failures returns `1`.

## 9. Troubleshooting

### 9.1 WinGet is unavailable

Check whether WinGet can be discovered:

```powershell
Get-Command winget.exe -ErrorAction SilentlyContinue
```

If unavailable, install or repair the Windows App Installer package and verify that WinGet is accessible from the current PowerShell session.

### 9.2 A dependency module is missing

Example:

```text
Dependency module not found:
C:\path\to\nvim-config\scripts\windows\08-shellcheck.ps1
```

This indicates that the bootstrap inventory references a module file that does not exist.

Check the module definitions in `bootstrap.ps1` and ensure that every filename matches the actual directory structure.

When a module is removed or renamed, update its corresponding bootstrap entry. For example, ShellCheck is managed by `00-core.ps1` and does not require a separate ShellCheck module.

### 9.3 An initializer function is missing

Verify that:

1. The module file exists.
2. The module is dot-sourced successfully.
3. The expected initializer function is defined.
4. The initializer name matches the corresponding bootstrap entry.

### 9.4 The property `Source` cannot be found

`Get-Application` returns a string path.

Incorrect:

```powershell
$Application = Get-Application -Name "git.exe"
$Application.Source
```

Correct:

```powershell
$Application = Get-Application -Name "git.exe"
$Application
```

Use the returned path directly instead of treating it as a command object.

### 9.5 The property `PythonPath` cannot be found

Verify that:

- Core initialization completes before dependent modules run.
- The Python provisioning module runs before modules that depend on its provider configuration.
- The Python module populates the shared state correctly.
- Modules define or check optional state properties before accessing them.

### 9.6 A command is not found after installation

Check whether the executable is available:

```powershell
Get-Command tool-name -ErrorAction SilentlyContinue
```

Inspect the current PATH:

```powershell
$env:PATH -split [System.IO.Path]::PathSeparator
```

The core module provides `Update-ProcessPath` to refresh the current process PATH. Modules installing tools into custom directories must also ensure those directories are added where required.

A new terminal session may be necessary when an installer modifies persistent user or machine PATH values.

### 9.7 A tool has the wrong version

Check the relevant module's version policy before reinstalling or updating the tool.

Some modules enforce exact versions, while others only verify that a suitable executable is available. Do not assume that every module automatically upgrades an existing installation.

### 9.8 A provisioning operation fails

Review the error message and final status report to identify the affected module or standalone script.

For modular bootstrap failures, inspect the relevant initializer and its verification helpers. For standalone failures, inspect the corresponding script's prerequisites, installation steps, and error handling.

## 10. Maintenance Guidelines

Changes to the provisioning system should preserve the separation between shared infrastructure, modular dependency responsibilities, and standalone installation workflows.

### 10.1 Adding or removing a module

When adding a module:

1. Create the module in `scripts/windows/`.
2. Choose a descriptive filename and appropriate execution position.
3. Define its initializer function.
4. Reuse core helpers wherever practical.
5. Define required shared-state properties before accessing them.
6. Implement installation and verification inside the module.
7. Add its filename and initializer function to the bootstrap inventory.
8. Ensure it runs after its prerequisites.

When removing a module:

1. Remove its file.
2. Remove its bootstrap inventory entry.
3. Remove obsolete initializer references.
4. Reassign any remaining responsibilities to the appropriate module.
5. Update the documentation.

### 10.2 Maintaining standalone scripts

Standalone scripts should retain their independent execution lifecycle.

When adding, removing, or renaming one:

- Update the standalone script inventory.
- Document its purpose and supported parameters.
- Keep its prerequisites and installation responsibilities clear.
- Verify the resulting executable and environment configuration.
- Avoid introducing duplicate installation responsibilities without a clear reason.

### 10.3 Maintaining shared infrastructure

Prefer core helpers for application discovery, WinGet installation, PATH refresh, status reporting, and shared error handling.

Keep package-specific installation and verification logic inside the relevant module.

Avoid inconsistent return types. In particular, executable-discovery helpers should have clearly defined return types so that modules do not treat string paths as objects.

### 10.4 PowerShell compatibility and error handling

The scripts use strict PowerShell execution settings:

```powershell
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
```

Maintain compatibility by following these practices:

- Initialize variables before accessing them.
- Define shared state properties before using them.
- Handle optional values explicitly.
- Capture native command exit codes immediately after execution.
- Use explicit error handling around installation and verification operations.
- Keep function names and responsibilities consistent.
- Avoid silently suppressing installation or verification failures.

## 11. Installation Locations

Neovim and the provisioning system use the following standard Windows locations:

| Path | Purpose |
|---|---|
| `%LOCALAPPDATA%\nvim` | Active Neovim configuration |
| `%LOCALAPPDATA%\nvim.bak` | Backup of the previous configuration |
| `%LOCALAPPDATA%\nvim-data` | Neovim runtime data |
| `%LOCALAPPDATA%\nvim-data.bak` | Optional backup of previous runtime data |
| `%TEMP%\nvim-config-windows` | Downloaded Windows dependency scripts |
| `%TEMP%\nvim-config-bootstrap.ps1` | Downloaded top-level dependency bootstrap |

Configuration files and runtime data are managed separately. Backing up the configuration does not automatically back up runtime data.

**Backup precautions:**

- Back up important personal files independently.
- Do not overwrite existing backup directories.
- Review the existing runtime-data directory before making changes to it.
- Preserve configuration and runtime-data backups until you no longer need them.

## 12. Scope and Responsibilities

The Windows installation and provisioning process separates configuration management from external dependency management.

| Responsibility | Managed by |
|---|---|
| Standard Neovim dependency provisioning | Modular dependency bootstrap |
| Additional development environments and utilities | Standalone dependency scripts |
| Shared installation infrastructure | `00-core.ps1` |
| Dependency execution and orchestration | `scripts/windows/bootstrap.ps1` |
| Downloading Windows dependency scripts | Root-level `bootstrap.ps1` |
| Neovim configuration installation and activation | Manual installation procedure |

Neither the modular bootstrap nor the standalone scripts are responsible for:

- Cloning the `nvim-config` repository.
- Backing up or replacing the user's existing Neovim configuration.
- Installing the configuration into the Neovim configuration directory.
- Removing or modifying existing configuration files.
- Configuring Neovim plugins.

Configuration installation remains a manual process. The project does not use a supported `install.ps1` configuration installer.

## 13. Current Limitations

- Windows is the currently documented installation platform.
- The configuration requires Neovim 0.12.0 or later.
- PowerShell 7 or later is required for Windows dependency provisioning.
- The dependency bootstrap provisions Git and the standard tools defined by its Windows modules.
- Additional development environments and utilities are available through standalone scripts.
- Configuration installation is manual; there is no supported `install.ps1` configuration installer.
- The installation procedure does not perform an automated local Neovim smoke test; automated validation is handled by CI.
- Existing configuration and runtime-data directories should be backed up before replacing them.
- Custom `NVIM_APPNAME` installation paths are not supported.

## 14. Architecture Overview

The Windows dependency provisioning system has two independent execution paths:

```text
             Windows Dependency Provisioning
                          |
              +-----------+-----------+
              |                       |
              v                       v
       Modular Bootstrap       Standalone Scripts
              |                       |
              v                       v
         bootstrap.ps1          Individual scripts
              |                 +-----+-----+
              v                 |     |     |
          00-core.ps1            v     v     v
              |                Go   Rust Docker
              v                Lua  Python ...
       Shared Infrastructure
              |
              v
        Numbered Modules
              |
              v
      Dependency Installation
              |
              v
          Verification
              |
              v
       Final Bootstrap Result
```

Configuration installation is a separate process:

```text
       Configuration Installation
                  |
                  v
        Back Up Existing Files
                  |
                  v
          Clone nvim-config
                  |
                  v
       Optional Git Metadata Removal
                  |
                  v
           Start Neovim
```

The modular bootstrap provides a consistent and ordered provisioning process for the standard Neovim dependency set. Standalone scripts preserve independent installation workflows for additional tools and development environments.

This separation keeps the provisioning system maintainable and extensible without forcing every available tool into a single installation sequence.

**Minimum installation. Compose the rest.**
