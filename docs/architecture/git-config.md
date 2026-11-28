# Git Configuration Guide

**Windows + WSL2 + Neovim**

## Introduction

This guide walks through configuring Git for a development environment
using Windows, WSL2 (Ubuntu), and Neovim.

The configuration covers:

-   Git identity
-   Default branch
-   Neovim as the Git editor
-   Useful Git defaults
-   Line-ending behavior
-   Credential management
-   GitHub authentication
-   Configuration verification

------------------------------------------------------------------------

# Part I: Basic Git Configuration

## 1. Configure Your Git Identity

Your Git identity determines the author name and email address recorded
in your commits.

Run these commands in PowerShell or your WSL2 terminal, replacing the
placeholders with your details:

``` bash
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

These settings apply globally to repositories in the respective
environment.

## 2. Configure Useful Git Defaults

Configure Git with sensible defaults for everyday development:

``` bash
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

### Configuration details

  -----------------------------------------------------------------------
  Setting                             Purpose
  ----------------------------------- -----------------------------------
  `init.defaultBranch`                Uses `main` for new repositories.

  `core.editor`                       Opens Neovim for Git editing tasks.

  `push.autoSetupRemote`              Automatically sets upstream on the
                                      first push.

  `fetch.prune`                       Removes outdated remote-tracking
                                      references.

  `rerere.enabled`                    Remembers previously resolved merge
                                      conflicts.

  `color.ui`                          Enables colored Git output.
  -----------------------------------------------------------------------

## 3. Configure Line Endings

Windows and Linux use different default line-ending conventions:

-   Windows: CRLF (`\r\n`)
-   Linux/WSL2: LF (`\n`)

Configure Git separately in each environment to avoid unnecessary
line-ending conversions.

**Windows PowerShell:**

``` powershell
git config --global core.autocrlf true
```

**WSL2 Ubuntu:**

``` bash
git config --global core.autocrlf input
```

This allows Git to normalize line endings when committing while
accommodating each operating system's conventions.

For repositories shared between Windows and WSL2, use a `.gitattributes`
file to define consistent repository line endings. A suggested
configuration is provided in Part II.

## 4. Configure Git Credentials

Git Credential Manager (GCM) securely manages Git authentication
credentials.

**Windows PowerShell:**

Configure Git to use Git Credential Manager:

``` powershell
git config --global credential.helper manager
```

Verify that it is available:

``` powershell
git credential-manager --version
```

If the command is unavailable, install Git Credential Manager before
proceeding.

### GitHub Authentication

GitHub CLI authentication is separate from Git Credential Manager
configuration.

Authenticate with GitHub:

``` bash
gh auth login
```

Verify your authentication:

``` bash
gh auth status
```

This allows you to use GitHub CLI features, including repository
management and pull-request workflows.

## 5. Verify Your Git Configuration

After applying the settings, verify your Git installation and
configuration:

``` bash
# Display Git version.
git --version

# Display global Git configuration.
git config --global --list

# Display configuration with its source files.
git config --show-origin --list
```

The `--show-origin` option helps identify whether a setting comes from
the system, global, or repository-specific configuration.

## 6. Final Configuration Checklist

-   [ ] Git is installed in Windows.
-   [ ] Git is installed in WSL2.
-   [ ] Git username and email are configured in both environments.
-   [ ] Default branch is set to `main`.
-   [ ] Neovim is configured as the Git editor.
-   [ ] Useful Git defaults are enabled.
-   [ ] Line endings are configured separately.
-   [ ] Git Credential Manager is available on Windows.
-   [ ] GitHub CLI authentication is verified.
-   [ ] Git configuration has been checked in both environments.

------------------------------------------------------------------------

# Part II: Shared Git Configuration for Windows and WSL2

## Introduction

To keep Git consistent across Windows and WSL2, use a shared
configuration file for common settings and separate configuration files
for operating-system-specific settings.

This approach provides:

-   One shared Git identity.
-   Consistent Git defaults.
-   Environment-specific line-ending settings.
-   Independent credential management.
-   Easier maintenance through your chezmoi dotfiles.

## 1. Create the Configuration Structure

Use the following structure in both environments:

``` text
~/
├── .gitconfig
└── .gitconfig.shared
```

-   `.gitconfig`: Environment-specific configuration.
-   `.gitconfig.shared`: Common configuration shared between Windows and
    WSL2.

Keep `.gitconfig.shared` in your dotfiles so chezmoi can deploy it to
both environments.

## 2. Configure Shared Settings

Create `~/.gitconfig.shared`:

``` ini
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

Replace the identity placeholders with your actual Git author
information.

## 3. Configure Windows Git

Create or edit:

`C:\Users\YourUser\.gitconfig`

``` ini
[include]
    path = ~/.gitconfig.shared

[core]
    autocrlf = true

[credential]
    helper = manager
```

The shared settings are imported, while Windows-specific settings remain
in the Windows configuration.

## 4. Configure WSL2 Git

Create or edit:

`~/.gitconfig`

``` ini
[include]
    path = ~/.gitconfig.shared

[core]
    autocrlf = input
```

WSL2 inherits the shared configuration and applies its own line-ending
behavior.

## 5. Configure Git Credential Management

Keep credentials independent between Windows and WSL2.

**Windows PowerShell:**

``` powershell
git config --global credential.helper manager
git credential-manager --version
```

**WSL2 Ubuntu:**

If you want to authenticate independently in WSL2, use Git Credential
Manager there as well, or configure your preferred SSH-based
authentication.

For GitHub CLI:

``` bash
gh auth login
gh auth status
```

Do not copy credential tokens or authentication secrets into
`.gitconfig.shared`.

## 6. Configure Consistent Repository Line Endings

For repositories shared across operating systems, use `.gitattributes`
to define the repository's intended line endings.

Example `.gitattributes`:

``` gitattributes
# Normalize text files to LF in the repository.
* text=auto

# Explicit text file rules.
*.lua text eol=lf
*.py text eol=lf
*.sh text eol=lf
*.ps1 text eol=crlf
*.bat text eol=crlf
*.cmd text eol=crlf

# Preserve binary files.
*.png binary
*.jpg binary
*.jpeg binary
*.gif binary
*.ico binary
```

This makes line-ending behavior explicit for important file types.
Adjust the PowerShell rules if your project standard is LF instead.

Avoid simultaneously editing the same working tree from Windows and
WSL2.

## 7. Verify the Configuration

Run these commands in both environments:

``` bash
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

## 8. Final Directory Structure

Your configuration should look like this:

**Windows**

``` text
C:\Users\YourUser\
├── .gitconfig          # Windows-specific settings and shared include
└── .gitconfig.shared   # Shared settings
```

**WSL2 Ubuntu**

``` text
~/
├── .gitconfig          # WSL2-specific settings and shared include
└── .gitconfig.shared   # Shared settings
```

The result is a maintainable Git configuration with common settings
centralized and operating-system differences isolated.
