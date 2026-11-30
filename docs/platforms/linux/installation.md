# Linux and macOS Installation

`nvim-config` requires **Neovim 0.12.0 or later** and is under active development.

Linux and macOS installation uses Neovim's standard configuration directory and a manual Git-based setup. The process consists of preparing the required dependencies, backing up any existing configuration, cloning the repository, and starting Neovim.

Windows installation is documented separately in [Windows Installation](../windows/installation.md).

## Requirements

Before installing, ensure the following tools are available:

- **Git** — required to clone the repository.
- **Neovim 0.12.0 or later** — required to use the configuration.
- **A compatible shell** — required to run the commands below.

Check the installed versions:

```bash
git --version
nvim --version
```

Install any missing dependencies using your operating system's package manager or the relevant official installation instructions.

The configuration may also require external executables for language servers, formatters, linters, debugging, and other integrations. These dependencies are managed separately from the Neovim configuration.

See [External Tools](../../architecture/external-tools.md) for dependency requirements and platform-specific guidance.

## Installation

### 1. Determine the Neovim configuration directory

Neovim uses the following default configuration directory:

```text
~/.config/nvim
```

If `XDG_CONFIG_HOME` is set, the configuration directory is resolved relative to it:

```text
$XDG_CONFIG_HOME/nvim
```

Check the active configuration path:

```bash
printf '%s\n' "${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
```

Use this path for the remaining installation steps.

### 2. Back up an existing configuration

If the configuration directory already exists, preserve it before installing the new configuration.

For example:

```bash
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
BACKUP_DIR="${CONFIG_DIR}.bak"

if [ -e "$CONFIG_DIR" ]; then
    if [ -e "$BACKUP_DIR" ]; then
        printf 'Backup already exists: %s\n' "$BACKUP_DIR"
        exit 1
    fi

    mv "$CONFIG_DIR" "$BACKUP_DIR"
fi
```

This renames the existing configuration directory instead of deleting or overwriting it.

If the backup path already exists, inspect it before proceeding. Do not overwrite an existing backup without confirming that its contents are no longer needed.

### 3. Clone the repository

Clone the project directly into Neovim's configuration directory:

```bash
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"

git clone https://github.com/hetfs/nvim-config.git "$CONFIG_DIR"
```

Verify that the repository contains the expected entry point:

```bash
test -f "$CONFIG_DIR/init.lua" \
    && printf 'Configuration entry point found.\n'
```

If cloning fails or the expected file is missing, inspect the destination before attempting another clone.

### 4. Optionally remove Git metadata

The cloned directory includes its `.git` metadata, allowing you to update the configuration later using Git.

If you want a standalone configuration without repository history or Git remotes, remove the metadata:

```bash
rm -rf "$CONFIG_DIR/.git"
```

This step is optional.

Removing `.git` prevents normal Git-based updates and repository operations from that configuration directory. Keep the metadata if you intend to maintain or update the configuration through Git.

### 5. Start Neovim

Launch Neovim:

```bash
nvim
```

Neovim loads the configuration from its standard configuration directory.

Check the startup output for errors and verify that the configuration initializes as expected.

## Installation paths

The configuration follows the XDG Base Directory environment variable when it is set.

| Purpose | Default path |
|---|---|
| Neovim configuration | `~/.config/nvim` |
| Configuration backup | `~/.config/nvim.bak` |
| Neovim runtime data | `~/.local/share/nvim` |
| Neovim state | `~/.local/state/nvim` |
| Neovim cache | `~/.cache/nvim` |

When `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, `XDG_STATE_HOME`, or `XDG_CACHE_HOME` is set, the corresponding paths are resolved relative to those directories.

The manual installation process replaces only the configuration directory. It does not automatically back up, replace, or remove Neovim's runtime-data, state, or cache directories.

## Updating the configuration

If the configuration was cloned with Git metadata, update it from the repository directory:

```bash
cd "${XDG_CONFIG_HOME:-$HOME/.config}/nvim"

git pull --ff-only
```

The `--ff-only` option prevents Git from creating an unexpected merge commit when the local branch has diverged from its upstream branch.

If the update cannot be fast-forwarded, inspect the local changes and repository history before proceeding.

If `.git` was removed during installation, use the manual backup and clone procedure to replace the configuration.

## Troubleshooting

### Neovim version is too old

The configuration requires Neovim 0.12.0 or later.

Check the installed version:

```bash
nvim --version
```

Upgrade Neovim using an appropriate installation method for your operating system before starting the configuration.

### Git is not installed

Check whether Git is available:

```bash
git --version
```

Install Git using your operating system's package manager or the official Git installation instructions.

### Permission denied

Check the permissions of the configuration directory and its parent:

```bash
ls -ld "${XDG_CONFIG_HOME:-$HOME/.config}"
```

Ensure that your user has permission to create and modify the configuration directory.

Avoid running the Neovim configuration installation with `sudo`. It should normally be installed under your user account.

### Configuration directory already exists

If the destination already exists, inspect it before cloning:

```bash
ls -la "${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
```

If it contains an existing configuration, back it up or move it to another location before proceeding.

Do not delete the directory unless you have confirmed that its contents are no longer needed.

### Git clone fails

Check network connectivity and repository access:

```bash
git ls-remote https://github.com/hetfs/nvim-config.git
```

If the destination directory was partially created by a failed clone, inspect it before removing or reusing it.

### Neovim reports startup errors

Start Neovim normally:

```bash
nvim
```

Inspect the reported errors and identify whether they originate from:

- Configuration loading.
- Missing plugins.
- Missing external executables.
- Unsupported Neovim APIs.
- Language-server or formatter initialization.

Check the relevant documentation before installing or changing dependencies.

### External tools are missing

The configuration does not automatically install all external tools during startup.

Install the required executables separately and ensure they are available on `PATH`.

See [External Tools](../../architecture/external-tools.md) for the project's dependency-management approach.

## Related documentation

- [Windows Installation](../windows/installation.md)
- [Windows Configuration](../windows/configuration.md)
- [External Tools](../../architecture/external-tools.md)
- [Architecture](../../architecture/architecture.md)
- [Roadmap](../../architecture/roadmap.md)
