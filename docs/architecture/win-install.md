 # Windows Installation

`nvim-config` requires **Neovim 0.12.0 or later**. The project is under active development.

## Windows

The installation uses PowerShell, Git, and Neovim's standard Windows configuration and data directories.

### 1. Install Windows dependencies

The repository contains the configuration installer and the Windows dependency scripts.

Run windows depenceis

### 2. Clone the repository

The repository provides a Windows dependency orchestrator:

```text
scripts/windows/win-depend.ps1
```

It provisions the Windows tools and development dependencies used by the configuration, including Neovim-related tools, language tooling, formatters, linters, and supporting utilities.


The configuration installer is located at the repository root:


Review the script before running it:

```powershell
Get-Content -LiteralPath .\install.ps1
```

The installer supports the following options:

| Parameter | Purpose |
| --- | --- |
| `-Repository` | Selects the Git repository to install. Defaults to `https://github.com/hetfs/nvim-config.git`. |
| `-SkipRuntimeDataBackup` | Skips the optional runtime-data backup. |

### 5. Install the configuration

Run the installer from the repository root:

```powershell
.\install.ps1
```


The default installation targets:

```text
%LOCALAPPDATA%\nvim
```

The installer uses the repository URL configured by its `Repository` parameter. The default is:

```text
https://github.com/hetfs/nvim-config.git
```
### 6. Understand the installation and backup locations

The default installation uses these locations:

| Path | Purpose |
| --- | --- |
| `%LOCALAPPDATA%\nvim` | Active Neovim configuration |
| `%LOCALAPPDATA%\nvim.bak` | Previous Neovim configuration |
| `%LOCALAPPDATA%\nvim-data` | Active Neovim runtime data |
| `%LOCALAPPDATA%\nvim-data.bak` | Previous runtime-data directory |

The configuration backup is created by moving the existing configuration directory:

```powershell
Move-Item $env:LOCALAPPDATA\nvim $env:LOCALAPPDATA\nvim.bak
```

This is a rename/move operation, not a timestamped copy.

Runtime-data backup is optional. When enabled, the existing runtime-data directory is moved to its backup location. The installer does not need to copy the entire runtime-data directory to preserve it.

Runtime data can contain plugin files, caches, logs, swap files, undo history, and other Neovim state.

**Backup precautions:**

- Make sure the backup destination is available before installation.
- Do not delete an existing backup unless you have decided that it is no longer needed.
- Keep important personal files backed up independently.

### 7. Skip runtime-data backup (optional)

If you do not want the installer to move the existing runtime-data directory, use:

```powershell
.\install.ps1 -SkipRuntimeDataBackup
```

This option skips the runtime-data backup operation. It does not disable the configuration backup.

Use it only when you intentionally do not need to preserve the existing runtime data.

### 8. Use a different repository (optional)

The installer accepts a custom Git repository URL:

```powershell
.\install.ps1 -Repository "https://github.com/hetfs/nvim-config.git"
```

The default repository is already the project's official repository, so this parameter is normally unnecessary.

### 9. Start Neovim

After installation, launch Neovim:

```powershell
nvim
```

## Current limitations

- Windows is the currently documented installation platform.
- The Windows dependency orchestrator provisions the tools defined by `scripts/windows/win-depend.ps1`.
- The configuration installer requires PowerShell 7, Git, and Neovim 0.12.0 or later.
- The installer does not run a local Neovim smoke test; CI handles automated validation.
- The installer moves existing configuration and, optionally, runtime data to their backup locations.
- Backups provide a recovery option but are not a substitute for independent backups of important personal files.
- Custom `NVIM_APPNAME` installation paths are not supported by this installer.

The project follows a staged development approach: establish a reliable native foundation first, then introduce additional tools and plugins when their requirements and validation procedures are ready.

**Minimum installation. Compose the rest.**
