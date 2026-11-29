# Linux and macOS Installation

`nvim-config` requires **Neovim 0.12.0 or later**. The project is under active development.

Linux and macOS installation is supported through the Bash installer described below. Windows installation is documented separately in [Windows Installation](win-install.md).

## Requirements

Before installing, ensure the following tools are available:

- **Bash** — required to run the installer.
- **Git** — required to clone the repository.
- **Neovim 0.12.0 or later** — required to use the configuration.

Check your installed versions:

```bash
bash --version
git --version
nvim --version
```

Install any missing dependencies using your operating system's package manager or the relevant official installation instructions.

## Installation

### 1. Clone the repository

```bash
git clone https://github.com/hetfs/nvim-config.git
cd nvim-config
```

### 2. Make the installer executable

```bash
chmod +x install.sh
```

### 3. Run the installer

```bash
./install.sh
```

The installer performs the following operations:

1. Checks the required commands and Neovim version.
2. Clones the repository into a temporary staging directory.
3. Validates the cloned repository by checking for `init.lua` and Git metadata.
4. Removes the cloned `.git` directory.
5. Preserves existing backups temporarily.
6. Renames existing configuration and runtime-data directories when present.
7. Activates the new configuration.
8. Removes previous backups after successful activation.

The existing configuration is not modified until the repository has been cloned and validated.

## Installation options

### Skip runtime-data backup

To leave the existing Neovim runtime-data directory untouched, use:

```bash
./install.sh --skip-runtime-data-backup
```

This option skips runtime-data backup and replacement. The configuration installation still proceeds normally.

### Use a different repository

To install from another Git repository:

```bash
./install.sh --repository "https://github.com/hetfs/nvim-config.git"
```

### Display help

```bash
./install.sh --help
```

## Installation paths and backups

The installer follows the XDG Base Directory environment variables when they are set.

| Purpose | Default path |
|---|---|
| Configuration | `~/.config/nvim` |
| Configuration backup | `~/.config/nvim.bak` |
| Runtime data | `~/.local/share/nvim` |
| Runtime-data backup | `~/.local/share/nvim.bak` |

When `XDG_CONFIG_HOME` or `XDG_DATA_HOME` is set, the corresponding paths are resolved relative to those directories instead.

### Backup behavior

The installer uses directory renames rather than copying existing directories.

- Existing `nvim` configuration is renamed to `nvim.bak`.
- Existing runtime data is renamed to `nvim.bak` in the runtime-data directory's parent.
- Only one regular backup is retained for each directory.
- Previous backups are preserved temporarily until the new installation succeeds.
- If installation fails during activation, the installer attempts to restore the previous directories.
- Previous backups are removed only after successful activation.

Rollback is best effort. If a filesystem operation fails during installation or recovery, inspect the reported paths before manually changing or removing directories.

## Start Neovim

After successful installation, start Neovim:

```bash
nvim
```

The configuration is installed in the standard Neovim configuration directory.

## Troubleshooting

### Neovim version is too old

The installer requires Neovim 0.12.0 or later.

Check the installed version:

```bash
nvim --version
```

Upgrade Neovim before running the installer again.

### Git is not installed

Check whether Git is available:

```bash
git --version
```

Install Git using your operating system's package manager or the official Git installation instructions.

### Permission denied

If the installer is not executable, run:

```bash
chmod +x install.sh
```

Then execute:

```bash
./install.sh
```

### Another installation may already be running

The installer creates a lock directory at:

```text
~/.config/nvim-install.lock
```

The location follows `XDG_CONFIG_HOME` when configured.

If the installer reports that the lock already exists, verify that another installation is not running before removing a stale lock directory.

### Installation fails

The installer attempts to restore existing configuration and runtime-data directories when activation fails.

Check the terminal output for recovery warnings and inspect the configuration and backup paths before retrying.

Do not remove backup or transaction directories until you have confirmed that the previous configuration and runtime data are safe.

## Related documentation

- [Windows Installation](win-install.md)
- [Dependencies](dependencies.md)
- [Architecture](../architecture.md)
- [Roadmap](roadmap.md)
