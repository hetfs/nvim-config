# nvim-config

A native-first, modular Neovim configuration built incrementally around Neovim's built-in capabilities.

> Minimum installation. Compose the rest.

`nvim-config` focuses on minimal installation, explicit plugin management, reproducible setup, and incremental development. It prioritizes Neovim's native capabilities and introduces external plugins only when they provide meaningful functionality.

## 1. Requirements

### Core requirements

| Dependency | Minimum version | Purpose | Official repository |
|---|---:|---|---|
| Neovim | 0.12.0 | Editor and native configuration APIs | [neovim/neovim](https://github.com/neovim/neovim) |
| Git | Recent version | Plugin management and Git integration | [git/git](https://github.com/git/git) |
| fd | Recent version | Fast file discovery | [sharkdp/fd](https://github.com/sharkdp/fd) |
| fzf | Recent version | Interactive fuzzy finding | [junegunn/fzf](https://github.com/junegunn/fzf) |
| ripgrep | Recent version | Fast text searching | [BurntSushi/ripgrep](https://github.com/BurntSushi/ripgrep) |

### Optional tools

These tools extend selected workflows but are not required for the basic configuration.

| Dependency | Purpose | Official repository |
|---|---|---|
| Lazygit | Terminal-based Git interface | [jesseduffield/lazygit](https://github.com/jesseduffield/lazygit) |
| ast-grep | Structural code search and rewriting | [ast-grep/ast-grep](https://github.com/ast-grep/ast-grep) |

### Language-specific dependencies

Language servers, formatters, linters, debuggers, and other development tools are managed separately from the Neovim configuration.

Their installation requirements depend on the language packs you use. See [External Tools](docs/architecture/external-tools.md) and the relevant language documentation.

The configuration does not silently install or update external executables during startup.

## 2. Installation

Choose the instructions for your operating system.

### Windows

**Requirements**

- Windows 10 or later.
- PowerShell 7 or later.
- Neovim 0.12.0 or later.
- Internet access.

#### 1. Provision dependencies

Open PowerShell 7 and run:

```powershell
$repo = 'https://api.github.com/repos/hetfs/nvim-config/contents/scripts/windows?ref=main'
$tempDir = Join-Path $env:TEMP 'nvim-config-windows'

New-Item -ItemType Directory -Path $tempDir -Force | Out-Null

$headers = @{
    'User-Agent' = 'nvim-config-bootstrap'
}

$files = Invoke-RestMethod -Uri $repo -Headers $headers

foreach ($file in $files) {
    if ($file.type -eq 'file' -and $file.name -like '*.ps1') {
        $destination = Join-Path $tempDir $file.name
        Invoke-WebRequest -Uri $file.download_url -OutFile $destination
    }
}

& (Join-Path $tempDir 'bootstrap.ps1')
```

The bootstrap process downloads the Windows PowerShell scripts into a temporary directory and starts dependency provisioning.

#### 2. Back up the existing configuration

```powershell
$configPath = Join-Path $env:LOCALAPPDATA 'nvim'
$backupPath = Join-Path $env:LOCALAPPDATA 'nvim.bak'

if (Test-Path $configPath) {
    if (Test-Path $backupPath) {
        throw "Backup already exists: $backupPath"
    }

    Rename-Item -Path $configPath -NewName 'nvim.bak'
}
```

#### 3. Clone the repository

```powershell
git clone https://github.com/hetfs/nvim-config.git "$env:LOCALAPPDATA\nvim"
```

#### 4. Optionally remove Git metadata

If you do not intend to manage the configuration as a Git checkout:

```powershell
Remove-Item -Path "$env:LOCALAPPDATA\nvim\.git" -Recurse -Force
```

#### 5. Start Neovim

```powershell
nvim
```

For additional Windows-specific instructions, see [Windows Installation](docs/platforms/windows/installation.md).

### Linux/macOS

**Requirements**

- Neovim 0.12.0 or later.
- Git.
- The required external tools listed in [Requirements](#1-requirements).
- Internet access.

#### 1. Install the required dependencies

Install Neovim, Git, fd, fzf, and ripgrep using the package manager or installation method appropriate for your operating system.

Official resources:

- [Neovim](https://github.com/neovim/neovim)
- [Git](https://git-scm.com/downloads)
- [fd](https://github.com/sharkdp/fd)
- [fzf](https://github.com/junegunn/fzf)
- [ripgrep](https://github.com/BurntSushi/ripgrep)

#### 2. Back up the existing configuration

```bash
if [ -d "$HOME/.config/nvim" ]; then
    if [ -e "$HOME/.config/nvim.bak" ]; then
        printf 'Backup already exists: %s\n' "$HOME/.config/nvim.bak" >&2
        exit 1
    fi

    mv "$HOME/.config/nvim" "$HOME/.config/nvim.bak"
fi
```

#### 3. Clone the repository

```bash
git clone https://github.com/hetfs/nvim-config.git "$HOME/.config/nvim"
```

#### 4. Optionally remove Git metadata

If you do not intend to manage the configuration as a Git checkout:

```bash
rm -rf "$HOME/.config/nvim/.git"
```

#### 5. Start Neovim

```bash
nvim
```

For Linux-specific installation instructions, see [Linux Installation](docs/platforms/linux/installation.md).

## 3. Project Structure

The repository separates configuration, language support, plugins, documentation, and platform-specific tooling.

```text
nvim-config/
├── docs/
│   ├── architecture/
│   ├── decisions/
│   ├── languages/
│   ├── maintenance/
│   ├── platforms/
│   └── plugins/
├── lua/
│   ├── config/
│   │   ├── dap/
│   │   └── formatters/
│   ├── langs/
│   │   ├── c/
│   │   ├── cpp/
│   │   ├── lua/
│   │   ├── markdown/
│   │   └── sql/
│   ├── lsp/
│   │   └── servers/
│   └── plugins/
│       └── neotest/
├── scripts/
│   ├── fixtures/
│   ├── linux/
│   ├── markdownlint/
│   ├── smoke-tests/
│   ├── tests/
│   └── windows/
├── .editorconfig
├── .gitattributes
├── .markdownlint-cli2.yaml
├── CONTRIBUTING.md
├── init.lua
├── LICENSE
├── README.md
└── stylua.toml
```

### Main directories

| Directory | Responsibility |
|---|---|
| `lua/config/` | Core editor configuration and shared workflows |
| `lua/langs/` | Language-specific configuration and integrations |
| `lua/lsp/servers/` | Individual language-server definitions |
| `lua/plugins/` | Plugin specifications and configuration |
| `scripts/` | Installation, dependency provisioning, and validation scripts |
| `docs/` | Architecture, decisions, language guides, platform instructions, and plugin documentation |

## 4. Architecture and Design

The configuration follows a native-first approach: use Neovim's built-in features where practical and add plugins when they provide clear value.

### Core principles

- **Native-first:** Prefer built-in Neovim APIs and capabilities.
- **Modular:** Keep language support and plugin configuration separated by responsibility.
- **Explicit:** Make installation, activation, and behavior intentional.
- **Reproducible:** Document dependencies and platform-specific setup.
- **Incremental:** Introduce features in stages and validate them before expanding.
- **Minimal:** Avoid unnecessary dependencies and duplicated functionality.

For a deeper explanation, see:

- [Architecture](docs/architecture/architecture.md)
- [Language Support](docs/architecture/language-support.md)
- [Adding a Language](docs/architecture/adding-a-language.md)
- [LSP Architecture](docs/architecture/lsp-architecture.md)
- [External Tools](docs/architecture/external-tools.md)

## 5. Language Support

Language support is organized into dedicated language modules under `lua/langs/`.

Each language pack can integrate the capabilities appropriate to that language:

- Language servers.
- Completion.
- Formatting.
- Linting.
- Syntax highlighting.
- Debugging.
- Testing.
- Language-specific workflows.

Not every language requires every capability. Optional tools remain separate from the core configuration.

### Supported languages and technologies

| Language or technology | Configuration | Documentation |
|---|---|---|
| C | `lua/langs/c/` | [C Support](docs/languages/c/support.md) |
| C++ | `lua/langs/cpp/` | [C++ Support](docs/languages/cpp/support.md) |
| CSS | `lua/langs/css.lua` | [Web Support](docs/languages/web/support.md) |
| Docker | `lua/langs/docker.lua` | [Docker Support](docs/languages/docker/support.md) |
| Go | `lua/langs/go.lua` | [Go Support](docs/languages/go/support.md) |
| HTML | `lua/langs/html.lua` | [Web Support](docs/languages/web/support.md) |
| JavaScript | `lua/langs/javascript.lua` | [JavaScript Support](docs/languages/javascript/support.md) |
| Lua | `lua/langs/lua.lua` | [Lua Support](docs/languages/lua/support.md) |
| Markdown | `lua/langs/markdown.lua` | [Markdown Support](docs/languages/markdown/support.md) |
| MDX | `lua/langs/mdx.lua` | [MDX Support](docs/languages/markdown/mdx.md) |
| PowerShell | `lua/langs/powershell.lua` | [PowerShell Support](docs/languages/powershell/support.md) |
| Python | `lua/langs/python.lua` | [Python Support](docs/languages/python/support.md) |
| Rust | `lua/langs/rust.lua` | [Rust Support](docs/languages/rust/support.md) |
| Shell | `lua/langs/shell.lua` | [Shell Support](docs/languages/shell/support.md) |
| SQL | `lua/langs/sql.lua` | [SQL Support](docs/languages/data/sql.md) |
| TOML | `lua/langs/data.lua` | [TOML Support](docs/languages/data/toml.md) |
| YAML | `lua/langs/data.lua` | [YAML Support](docs/languages/data/yaml.md) |
| JSON / JSONC / JSON5 | `lua/langs/data.lua` | [JSON Support](docs/languages/data/json.md) |
| jq | `lua/langs/data.lua` | [jq Support](docs/languages/data/jq.md) |

For the overall language architecture and implementation conventions, see [Adding a Language](docs/architecture/adding-a-language.md).

## 6. Core Workflows

### LSP

Language-server configuration uses Neovim's native LSP APIs:

- `vim.lsp.config()`
- `vim.lsp.enable()`

Server-specific definitions are maintained separately from shared LSP behavior.

See [LSP Architecture](docs/architecture/lsp-architecture.md) and [LSP Configuration](docs/decisions/lsp-configuration.md).

### Completion

Completion is provided through the configured completion plugins and snippets integration.

See [Blink Completion](docs/plugins/completion/blink-cmp-completion.md).

### Formatting

Formatting is explicitly triggered rather than automatically applied on save.

- Run `:Format` to format the current buffer.
- Use `<leader>cf` to invoke manual formatting.
- Format-on-save is disabled.

See the relevant language documentation for formatter choices and configuration.

### Git integration

Git workflows are integrated into Neovim through dedicated plugins and terminal tools.

See [Git Integration](docs/architecture/git-integration.md).

### Projects and sessions

Project detection and session management are separate workflows.

- Project detection does not automatically change the working directory.
- Sessions are managed explicitly.
- Session operations use the configured `mini.sessions` integration.

See [Architecture](docs/architecture/architecture.md) for the overall design.

### Debugging

Debugging uses the configured DAP integrations, with language-specific adapters and configurations.

See [DAP Configuration](docs/plugins/debugging/dap-configuration.md).

## 7. Plugin Management

Plugins are managed using Neovim's native `vim.pack` interface.

The project does not use `lazy.nvim` or Mason as its default plugin or external-tool management system.

### Plugin policy

Plugin decisions distinguish between:

1. Approval — a plugin has been considered and accepted.
2. Installation — its repository has been added.
3. Activation — its configuration is loaded.
4. Behavioral acceptance — its functionality has been tested and accepted.

A plugin being approved or installed does not automatically mean it is active or fully validated.

See:

- [Plugin Policy](docs/plugins/plugin-policy.md)
- [Plugin Inventory](docs/plugins/plugin-inventory.md)
- [AI Integration](docs/plugins/ai-integration.md)

## 8. Development Roadmap

Development is incremental. Features are introduced, documented, and validated in stages.

The roadmap records planned work and implementation progress.

See [Roadmap](docs/architecture/roadmap.md).

## 9. Validation and Testing

The repository includes scripts and configuration for validating the codebase and selected workflows.

Validation may include:

- Lua syntax checks.
- PowerShell syntax checks.
- Markdown linting.
- Language-server checks.
- Formatter checks.
- Plugin workflow tests.
- Platform-specific smoke tests.

Testing status should distinguish between implemented, tested, and platform-verified functionality. A successful test on one operating system does not imply verification on every supported platform.

See the relevant testing and plugin documentation under `docs/`.

## 10. Documentation

Documentation is organized by topic.

| Directory | Contents |
|---|---|
| `docs/architecture/` | Architecture, language support, LSP, keymaps, external tools, and roadmap |
| `docs/decisions/` | Architectural and implementation decisions |
| `docs/languages/` | Language-specific setup and capabilities |
| `docs/maintenance/` | Maintenance and recovery procedures |
| `docs/platforms/` | Operating-system installation and configuration |
| `docs/plugins/` | Plugin policy, inventory, and plugin-specific configuration |

### Important documentation

- [Architecture](docs/architecture/architecture.md)
- [Adding a Language](docs/architecture/adding-a-language.md)
- [External Tools](docs/architecture/external-tools.md)
- [Git Integration](docs/architecture/git-integration.md)
- [Keymaps](docs/architecture/keymaps.md)
- [Language Support](docs/architecture/language-support.md)
- [LSP Architecture](docs/architecture/lsp-architecture.md)
- [Roadmap](docs/architecture/roadmap.md)
- [Plugin Inventory](docs/plugins/plugin-inventory.md)
- [Plugin Policy](docs/plugins/plugin-policy.md)

## 11. Contributing

Contributions should follow the project's architecture and design principles.

Before proposing changes:

- Review the relevant documentation.
- Keep modules focused and maintainable.
- Prefer native Neovim capabilities when appropriate.
- Avoid introducing unnecessary dependencies.
- Document new external tools and platform requirements.
- Validate changes using the available checks.
- Update documentation when behavior or project structure changes.

See [CONTRIBUTING.md](CONTRIBUTING.md).

---

## ☕ Support My Work

<h3 align="center">Tech is a tool. Real innovation comes from how we use it to empower others</h3>

<div align="center">

<a href="https://www.buymeacoffee.com/hetfs01f">
  <img src="https://img.shields.io/badge/Support-Buy%20Me%20a%20Coffee-FFDD00?style=for-the-badge&amp;logo=buymeacoffee&amp;logoColor=black" alt="Support my work on Buy Me a Coffee" />
</a>

<p>
  <a href="https://m.facebook.com/profile.php?id=100090714730738">
    <img src="https://img.shields.io/badge/Facebook-0866FF?style=flat&amp;logo=facebook&amp;logoColor=white" alt="Facebook" />
  </a>
  <a href="https://t.me/+h941uu74P6I0NDY0">
    <img src="https://img.shields.io/badge/Telegram-26A5E4?style=flat&amp;logo=telegram&amp;logoColor=white" alt="Telegram" />
  </a>
  <a href="https://x.com/hetf01">
    <img src="https://img.shields.io/badge/X-000000?style=flat&amp;logo=x&amp;logoColor=white" alt="X" />
  </a>
  <a href="https://youtube.com/@hetfs01">
    <img src="https://img.shields.io/badge/YouTube-FF0000?style=flat&amp;logo=youtube&amp;logoColor=white" alt="YouTube" />
  </a>
</p>

</div>

---

See [LICENSE](LICENSE).

## Star History

<a href="https://www.star-history.com/?repos=hetfs%2Fhetfs%2Chetfs%2Fnvim-config&amp;type=date&amp;legend=top-left">
  <picture>
    <source
      media="(prefers-color-scheme: dark)"
      srcset="https://api.star-history.com/chart?repos=hetfs/hetfs%2Chetfs/nvim-config&amp;type=date&amp;theme=dark&amp;legend=top-left"
    />
    <source
      media="(prefers-color-scheme: light)"
      srcset="https://api.star-history.com/chart?repos=hetfs/hetfs%2Chetfs/nvim-config&amp;type=date&amp;legend=top-left"
    />
    <img
      alt="Star history chart for hetfs/hetfs and hetfs/nvim-config"
      src="https://api.star-history.com/chart?repos=hetfs/hetfs%2Chetfs/nvim-config&amp;type=date&amp;legend=top-left"
    />
  </picture>
</a>

