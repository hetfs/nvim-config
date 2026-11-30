# Git Configuration Guide

**Windows + WSL2 + Neovim**

## Introduction

This guide describes how to configure Git for a development environment using Windows, WSL2 (Ubuntu), and Neovim.

It covers:

- Git identity.
- Default branch.
- Neovim as the Git editor.
- Useful Git defaults.
- Line-ending behavior.
- Credential management.
- GitHub authentication.
- Shared configuration across Windows and WSL2.
- Configuration verification.

Windows and WSL2 maintain separate Git installations and global configuration files. Common settings can be centralized in a shared configuration file, while operating-system-specific settings remain independent.

---

# Part I: Basic Git Configuration

## 1. Configure Git Identity

Your Git identity determines the author name and email address recorded in your commits.

Run these commands in PowerShell and your WSL2 terminal, replacing the placeholders with your details:

```bash
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

These settings apply globally to repositories using the respective Git installation.

**Important:** Windows and WSL2 have separate global Git configurations. Configuring your identity in one environment does not automatically configure it in the other.

## 2. Configure Useful Git Defaults

Configure Git with sensible defaults for everyday development:

```bash
# Use main as the default branch for new repositories.
git config --global init.defaultBranch main

# Use Neovim for commit messages and interactive editing.
git config --global core.editor "nvim"

# Automatically configure upstream when pushing a new branch.
git config --global push.autoSetupRemote true

# Remove stale remote-tracking branches during fetch.
git config --global fetch.prune true

# Reuse recorded conflict resolutions.
git config --global rerere.enabled true

# Enable automatic terminal colors.
git config --global color.ui auto
```

### Configuration reference

| Setting | Purpose |
| --- | --- |
| `init.defaultBranch` | Uses `main` for newly initialized repositories. |
| `core.editor` | Uses Neovim for Git editing tasks. |
| `push.autoSetupRemote` | Automatically sets the upstream when pushing a new branch for the first time. |
| `fetch.prune` | Removes stale remote-tracking references during fetch. |
| `rerere.enabled` | Remembers previously resolved merge conflicts. |
| `color.ui` | Enables colored Git output. |

**Neovim requirement:** The `nvim` command must be available through PATH in the environment running Git. If Neovim is installed only on Windows, ensure WSL2 can resolve the Windows executable before using this setting there.

## 3. Configure Line Endings

Windows and Linux use different default line-ending conventions:

- Windows: CRLF (`\r\n`).
- Linux/WSL2: LF (`\n`).

If you maintain separate Git configurations, you can configure each environment independently.

**Windows PowerShell:**

```powershell
git config --global core.autocrlf true
```

**WSL2 Ubuntu:**

```bash
git config --global core.autocrlf input
```

These settings provide different working-tree behavior:

- `true`: Converts LF to CRLF when checking out text files on Windows and normalizes CRLF to LF when committing.
- `input`: Converts CRLF to LF when committing but does not convert LF to CRLF during checkout.

For repositories shared between Windows and WSL2, prefer a repository-level `.gitattributes` file to define consistent line-ending rules. See Part II.

## 4. Configure Git Credentials

Git Credential Manager (GCM) manages Git authentication credentials and can integrate with supported authentication providers.

**Windows PowerShell:**

Configure Git to use Git Credential Manager:

```powershell
git config --global credential.helper manager
```

Verify availability:

```powershell
git credential-manager --version
```

If the command is unavailable, install Git Credential Manager before proceeding.

Credential helpers are environment-specific. Configuring GCM in Windows does not automatically configure it for the WSL2 Git installation.

### GitHub authentication

GitHub CLI authentication is separate from Git Credential Manager configuration.

Authenticate with GitHub:

```bash
gh auth login
```

Verify authentication:

```bash
gh auth status
```

GitHub CLI provides access to GitHub features such as repository management and pull-request workflows.

GCM and GitHub CLI serve related but distinct purposes. Configuring one does not automatically configure the other.

## 5. Verify Your Git Configuration

After applying the settings, verify your Git installation and configuration:

```bash
# Display Git version.
git --version

# Display global Git configuration.
git config --global --list

# Display effective configuration with its source.
git config --show-origin --list
```

The `--show-origin` option identifies the configuration file supplying each setting.

Git configuration can come from several levels:

1. System configuration.
2. Global configuration.
3. Repository-local configuration.
4. Command-specific configuration.

More specific configuration can override values defined at broader levels.

## 6. Final Configuration Checklist

- [ ] Git is installed in Windows.
- [ ] Git is installed in WSL2.
- [ ] Git username and email are configured in both environments.
- [ ] Default branch is set to `main`.
- [ ] Neovim is configured as the Git editor.
- [ ] The `nvim` executable is available in each environment.
- [ ] Useful Git defaults are enabled.
- [ ] Line endings are configured appropriately.
- [ ] Git Credential Manager is available on Windows.
- [ ] GitHub CLI authentication is verified where required.
- [ ] Git configuration has been checked in both environments.

---

# Part II: Shared Git Configuration for Windows and WSL2

## Introduction

To keep Git consistent across Windows and WSL2, use a shared configuration file for common settings and separate configuration files for operating-system-specific settings.

This approach provides:

- One shared Git identity.
- Consistent Git defaults.
- Environment-specific line-ending settings.
- Independent credential management.
- Easier maintenance through chezmoi.

The shared configuration file must be deployed to both environments. Windows and WSL2 do not automatically share their home directories or Git configuration files.

## 1. Create the Configuration Structure

Use the following structure in both environments:

```text
~/
├── .gitconfig
└── .gitconfig.shared
```

Responsibilities:

- `.gitconfig`: Environment-specific settings and the shared configuration include.
- `.gitconfig.shared`: Common settings used by both environments.

Keep `.gitconfig.shared` in your chezmoi dotfiles so it can be deployed consistently.

## 2. Configure Shared Settings

Create `~/.gitconfig.shared`:

```ini
[user]
    name = Your Name
    email = you@example.com

[init]
    defaultBranch = main

[core]
    editor = nvim

[push]
    autoSetupRemote = true

[fetch]
    prune = true

[rerere]
    enabled = true

[color]
    ui = auto
```

Replace the identity placeholders with your actual Git author information.

Only include settings that should behave consistently in both environments. Keep credentials and operating-system-specific settings out of this file.

## 3. Configure Windows Git

Create or edit:

`C:\Users\YourUser\.gitconfig`

```ini
[include]
    path = ~/.gitconfig.shared

[core]
    autocrlf = true

[credential]
    helper = manager
```

The shared settings are imported, while Windows-specific settings remain in the Windows configuration.

The `~` in the include path resolves relative to the Windows user's home directory.

## 4. Configure WSL2 Git

Create or edit:

`~/.gitconfig`

```ini
[include]
    path = ~/.gitconfig.shared

[core]
    autocrlf = input
```

WSL2 imports the shared settings and applies its own line-ending behavior.

Ensure `.gitconfig.shared` exists in the WSL2 user's home directory. It is not automatically available merely because the Windows copy exists.

## 5. Configure Credential Management

Keep credential management independent between Windows and WSL2.

### Windows

Configure Git Credential Manager:

```powershell
git config --global credential.helper manager
git credential-manager --version
```

### WSL2

Choose an authentication method appropriate for the WSL2 environment:

- Install and configure Git Credential Manager for Linux.
- Configure SSH authentication with an appropriate key.
- Use another supported credential helper.

Do not assume that the Windows credential helper is available to the Linux Git installation.

### GitHub CLI

If GitHub CLI is installed in the environment, authenticate independently:

```bash
gh auth login
gh auth status
```

Do not copy authentication tokens, private keys, or other credentials into `.gitconfig.shared`.

## 6. Configure Consistent Repository Line Endings

For repositories shared across operating systems, use `.gitattributes` to define the repository's intended line endings.

Example:

```gitattributes
# Normalize text files to LF in the repository.
* text=auto

# Explicit text file rules.
*.lua  text eol=lf
*.py   text eol=lf
*.sh   text eol=lf
*.ps1  text eol=crlf
*.bat  text eol=crlf
*.cmd  text eol=crlf

# Preserve binary files.
*.png  binary
*.jpg  binary
*.jpeg binary
*.gif  binary
*.ico  binary
```

This configuration establishes:

- LF as the repository representation for automatically detected text files.
- Explicit LF rules for Lua, Python, and shell scripts.
- Explicit CRLF rules for PowerShell and Windows batch scripts.
- No text conversion for the listed binary formats.

Adjust the file-specific rules to match the project's actual conventions.

`.gitattributes` takes precedence over `core.autocrlf` for paths with explicit attribute rules. The repository's attributes should therefore be treated as the authoritative definition of file-specific line endings.

For an existing repository, review the current working-tree changes before introducing or changing line-ending rules. A normalization change may require renormalizing tracked files.

Avoid simultaneously editing the same working tree from Windows and WSL2. Prefer separate working trees or a consistent choice of environment for each repository.

## 7. Verify the Shared Configuration

Run these commands in both environments:

```bash
# Show all effective configuration.
git config --list

# Show configuration sources.
git config --show-origin --list

# Verify identity.
git config user.name
git config user.email

# Verify editor.
git config core.editor

# Verify line-ending setting.
git config core.autocrlf

# Verify Git version.
git --version
```

Check that the shared configuration is actually loaded:

```bash
git config --get include.path
```

Because included configuration settings are expanded into the effective configuration, the most reliable verification is to inspect their origins:

```bash
git config --show-origin --get user.name
git config --show-origin --get core.editor
```

Verify that the expected shared file supplies the common settings and that the environment-specific configuration supplies `core.autocrlf`.

## 8. Final Directory Structure

**Windows**

```text
C:\Users\YourUser\
├── .gitconfig          # Windows-specific settings and shared include
└── .gitconfig.shared   # Shared settings
```

**WSL2 Ubuntu**

```text
~/
├── .gitconfig          # WSL2-specific settings and shared include
└── .gitconfig.shared   # Shared settings
```

The resulting arrangement centralizes common Git settings while keeping environment-specific behavior separate.

## Maintenance

- Keep shared settings limited to configuration common to both environments.
- Keep credential helpers and authentication details environment-specific.
- Deploy the shared configuration to both home directories.
- Keep `.gitattributes` aligned with the repository's file conventions.
- Verify the `nvim` executable independently in Windows and WSL2.
- Review configuration origins when a setting does not behave as expected.
- Avoid editing the same working tree simultaneously from Windows and WSL2.
- Revalidate both environments after changing shared or environment-specific settings.
