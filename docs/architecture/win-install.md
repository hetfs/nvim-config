# Windows Installation

`nvim-config` requires **Neovim 0.12.0 or later** and is under active development.

Windows installation uses PowerShell 7, Git, and Neovim's standard Windows configuration and runtime-data directories.

## Requirements

- Windows 10 or later.
- PowerShell 7 or later.
- Git.
- An internet connection.

## 1. Install Windows Dependencies

Open PowerShell 7 and run the following commands to download and execute the bootstrap script directly from GitHub:

```powershell
$BootstrapUrl = 'https://raw.githubusercontent.com/hetfs/nvim-config/main/bootstrap.ps1'
$BootstrapPath = Join-Path $env:TEMP 'nvim-config-bootstrap.ps1'

Invoke-WebRequest -Uri $BootstrapUrl -OutFile $BootstrapPath
Unblock-File -LiteralPath $BootstrapPath

& $BootstrapPath
```

The bootstrap downloads the top-level PowerShell scripts from:

```text
scripts/windows/
```

It then executes the dependency orchestrator:

```text
scripts/windows/win-depend.ps1
```

The dependency scripts provision the Windows tools and development dependencies used by the configuration, including language tooling, formatters, linters, compilers, and supporting utilities.

Downloaded scripts are retained in:

```powershell
$env:TEMP\nvim-config-windows
```

This allows individual dependency scripts to be run again without downloading them separately.

**Note:** The dependency bootstrap does not install Git. Git is required for the configuration installation in the next steps.

## 2. Install Standalone Language-Specific Tools

Language-specific installers can also be executed independently. This is useful when you want to install, update, or rerun the tools for a particular language without running the complete dependency orchestrator.

Open PowerShell 7 and navigate to the downloaded scripts directory:

```powershell
Set-Location (Join-Path $env:TEMP 'nvim-config-windows')
```

The available standalone installers include:

| Script | Purpose |
| --- | --- |
| `c_cpp.ps1` | C and C++ development tools |
| `go.ps1` | Go development tools |
| `jq-lsp.ps1` | jq language-server tooling |
| `json.ps1` | JSON development tools |
| `lua54-install.ps1` | Lua 5.4 |
| `luarocks.ps1` | LuaRocks |
| `markdown-deps.ps1` | Markdown dependencies |
| `mdx.ps1` | Markdown-related tooling |
| `powershell.ps1` | PowerShell development tools |
| `python.ps1` | Python development tools |
| `rust.ps1` | Rust development tools |
| `sql-tools.ps1` | SQL development tools |
| `toml.ps1` | TOML development tools |
| `yaml.ps1` | YAML development tools |

Run the installer corresponding to the language or tools you need.

For example, install Rust development tools:

```powershell
.\rust.ps1
```

Install C and C++ development tools:

```powershell
.\c_cpp.ps1
```

Install Python development tools:

```powershell
.\python.ps1
```

**Notes:**

- Run standalone installers from PowerShell 7 or later.
- Some installers require additional system components, such as compilers, SDKs, or external development tools.
- Each installer manages its own dependencies and installation checks.
- Running an individual installer does not rerun the complete dependency orchestrator.
- The scripts are retained in the temporary directory and can be executed again when needed.

The complete dependency setup remains available through `win-depend.ps1`.

## 3. Obtain the Configuration Installer

Clone the repository into a working directory:

```powershell
git clone https://github.com/hetfs/nvim-config.git
Set-Location .\nvim-config
```

The repository contains the configuration installer:

```text
install.ps1
```

Review the installer before running it:

```powershell
Get-Content -LiteralPath .\install.ps1
```

The installer requires PowerShell 7 or later, Git, and Neovim 0.12.0 or later.

## 4. Install the Configuration

From the repository root, run:

```powershell
.\install.ps1
```

The installer clones the configured repository into a staging directory, validates the configuration, removes Git metadata, and activates it under:

```text
%LOCALAPPDATA%\nvim
```

The default repository is:

```text
https://github.com/hetfs/nvim-config.git
```

The installer uses this repository by default, so no additional parameters are required for a standard installation.

## 5. Installation and Backup Locations

The installer uses the following directories:

| Path | Purpose |
| --- | --- |
| `%LOCALAPPDATA%\nvim` | Active Neovim configuration |
| `%LOCALAPPDATA%\nvim.bak` | Previous configuration |
| `%LOCALAPPDATA%\nvim-data` | Active Neovim runtime data |
| `%LOCALAPPDATA%\nvim-data.bak` | Previous runtime-data directory |

Existing configuration and runtime-data directories are **renamed rather than copied**. The installer retains one backup of each.

Previous backups are preserved during installation and discarded only after the new configuration has been successfully activated.

Neovim runtime data may contain plugin files, caches, logs, swap files, undo history, and other application state.

**Backup precautions:**

- Back up important personal files independently before installation.
- Do not manually remove backup directories unless you no longer need their contents.
- If installation fails, review the reported paths and recovery information before attempting another installation.

## 6. Optional Installation Parameters

### Skip runtime-data backup

To leave the existing runtime-data directory untouched, use:

```powershell
.\install.ps1 -SkipRuntimeDataBackup
```

This option skips runtime-data backup handling. It does **not** disable the configuration backup.

### Use a different repository

The installer accepts a custom Git repository URL:

```powershell
.\install.ps1 -Repository 'https://github.com/hetfs/nvim-config.git'
```

The official repository is used by default, so this parameter is normally unnecessary.

## 7. Start Neovim

After successful installation, launch Neovim:

```powershell
nvim
```

## Current Limitations

- Windows is the currently documented installation platform.
- The dependency bootstrap provisions tools defined by the Windows dependency scripts.
- Standalone language installers are available for individual dependency installation.
- The configuration installer requires PowerShell 7 or later, Git, and Neovim 0.12.0 or later.
- The installer does not perform a local Neovim smoke test; automated validation is handled by CI.
- Existing configuration and, optionally, runtime data are moved to backup locations.
- Backups provide a recovery option but are not a substitute for independent backups of important personal files.
- Custom `NVIM_APPNAME` installation paths are not supported.

## Development Approach

The project follows a staged development approach: establish a reliable native foundation first, then introduce additional tools and plugins as their requirements and validation procedures become ready.

**Minimum installation. Compose the rest.**
