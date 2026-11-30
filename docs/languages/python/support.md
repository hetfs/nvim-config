# Python Support

- **Status:** Complete
- **Roadmap stage:** Stage 13 — Language Packs
- **Test environment:** Windows, Neovim 0.12.6
- **Dependency provisioning:** `scripts/windows/python.ps1`
- **Project and environment manager:** uv
- **Language server:** ty
- **Linting and formatting:** Ruff
- **Test runner:** pytest

## 1. Overview

Python support integrates project and environment management, language-server functionality, linting, formatting, syntax highlighting, and common development workflows into `nvim-config`.

The implementation uses:

- **uv** for Python project, environment, dependency, and isolated tool management.
- **ty** for language-server functionality and type diagnostics.
- **Ruff** for standalone linting, editor-side lint diagnostics, and formatting.
- **pytest** for Python test execution.
- **Neovim's native LSP client** for language-server communication.
- **nvim-lspconfig** for maintained language-server definitions.
- **Conform** for formatting integration.
- **Tree-sitter** for syntax parsing and highlighting.
- **Buffer-local keymaps** for common Python development workflows.

The implementation follows the repository's native-first approach:

- External tools are installed and managed outside Neovim.
- Neovim discovers executables through the environment.
- Project tools and globally installed CLI tools retain separate responsibilities.
- Native Neovim APIs own LSP configuration and activation.
- Plugins provide supporting functionality rather than replacing native capabilities.

The Python language pack does not install dependencies, create virtual environments, or modify project configuration when Neovim starts.

## 2. Architecture and Design Decisions

| Concern | Decision |
|---|---|
| Python project and environment management | `uv` |
| Language server and type diagnostics | `ty` |
| Editor lint diagnostics | Ruff native language server |
| Standalone linting | Ruff CLI |
| Formatting | Ruff through Conform's `ruff_format` |
| Python test runner | `pytest` |
| Native LSP client | Neovim built-in LSP |
| LSP server definitions | `nvim-lspconfig` |
| Project configuration | `pyproject.toml` |
| Dependency lockfile | `uv.lock`, when maintained by the project |
| Syntax highlighting | Existing Tree-sitter installation |
| External-tool discovery | Environment and project virtual environment |
| Windows dependency provisioning | `scripts/windows/python.ps1` |
| Tool installation from Neovim | Not permitted |
| Mason | Not used |

### 2.1 Responsibility boundaries

| Component | Responsibility |
|---|---|
| uv | Project, environment, dependency, lockfile, and isolated tool management |
| ty | Python language-server functionality and type diagnostics |
| Ruff CLI | Standalone linting |
| Ruff LSP | Editor-side lint diagnostics |
| Conform | Formatting integration |
| pytest | Python test execution |
| Tree-sitter | Syntax parsing and highlighting |
| Neovim native LSP | Language-server communication and lifecycle |
| nvim-lspconfig | Maintained server definitions |
| Python keymaps | Buffer-local development workflows |
| Windows installer | External command-line tool provisioning |

Ty and Ruff run as separate LSP clients. Ruff's language server does not replace Ty, and Ty does not replace Ruff's linting functionality.

Ruff's LSP integration is used for diagnostics only. Formatting remains a separate Conform workflow.

The installer provisions command-line tools independently of Neovim. The language pack configures and uses those tools but does not manage their installation.

## 3. Windows Dependency Provisioning

### 3.1 Installer location and invocation

The standalone Windows Python dependency installer is:

```text
scripts/windows/python.ps1
```

Run it explicitly from PowerShell 7:

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File ".\scripts\windows\python.ps1"
```

Alternatively, from the `scripts/windows` directory:

```powershell
.\python.ps1
```

The script is Windows-specific. It checks the operating-system platform and stops if it is run on another platform.

It is a standalone dependency script, not a Neovim plugin installer or a language-pack setup operation.

### 3.2 Tools installed by the script

The installer provisions four command-line tools:

| Tool | Provisioning method | Purpose |
|---|---|---|
| `uv` | Official Astral PowerShell installer | Project, environment, dependency, and tool management |
| `ty` | Official Astral PowerShell installer | Python language server and type diagnostics |
| `ruff` | Official Astral PowerShell installer | Linting, formatting, and native LSP diagnostics |
| `pytest` | `uv tool install pytest` | Isolated global Python test-runner command |

The first three tools are installed using their official Astral installer scripts:

- `https://astral.sh/uv/install.ps1`
- `https://astral.sh/ty/install.ps1`
- `https://astral.sh/ruff/install.ps1`

The script downloads each installer over HTTPS and executes the returned PowerShell script.

It then refreshes the current process's `PATH`, checks that the executable can be discovered, and runs its version command.

The installer does not pin tool versions. Its behavior is based on the versions supplied by the official installers and the current `uv` tool installation process.

### 3.3 pytest as an isolated uv tool

Unlike `uv`, `ty`, and Ruff, pytest is not installed through a separate Astral executable installer.

The script installs it with:

```powershell
uv tool install pytest
```

This creates an isolated tool environment managed by `uv` and exposes the `pytest` command through uv's tool executable directory.

This installation is intended to make the `pytest` command available from PowerShell without adding pytest to every Python project.

It does not add pytest to a project's `pyproject.toml`, `uv.lock`, or `.venv`.

This distinction matters for the editor test mapping:

- A globally installed uv-managed `pytest` tool provides the `pytest` command.
- A command such as `python -m pytest` requires pytest to be installed in the selected Python interpreter's environment.
- Installing pytest with `uv tool install` does not automatically satisfy that interpreter-level requirement.

Projects that use the existing `python -m pytest` mapping must declare and install pytest in their project environment, for example as a development dependency. The globally installed tool remains useful for direct PowerShell execution.

### 3.4 Existing tools and the `-Force` option

By default, the script checks whether each executable is already available.

If a tool is found, its version is checked and the installer skips reinstalling it.

Use `-Force` to request installer execution for the Astral tools and reinstall the uv-managed pytest tool:

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File ".\scripts\windows\python.ps1" -Force
```

The pytest reinstall path first attempts:

```powershell
uv tool uninstall pytest
```

If the existing pytest command is not managed by `uv`, the script reports that the uninstall could not be completed and continues to the installation attempt. An existing executable that conflicts with uv's tool installation may still prevent successful installation.

`-Force` does not pin a version or select a specific release. It reruns the installation workflow using the installers and package resolution available at execution time.

### 3.5 Optional Ty PowerShell completion

The script supports optional PowerShell command completion for `ty`.

Enable it with:

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File ".\scripts\windows\python.ps1" -ConfigureTyCompletion
```

The script adds this line to the current PowerShell profile:

```powershell
(& ty generate-shell-completion powershell) | Out-String | Invoke-Expression
```

It creates the profile directory and file if they do not exist, and checks whether the completion line is already present before appending it.

After configuration, restart PowerShell or reload the profile:

```powershell
. $PROFILE
```

This completion configuration belongs to PowerShell, not Neovim. It does not change Python language-server completion inside the editor.

The optional completion behavior follows Ty's documented PowerShell setup. <Cite refs={["turn299660search2","turn299660search4"]} />

### 3.6 PATH handling and verification

The installer refreshes the current process's `PATH` using the machine-level and user-level PATH values. It also includes `$HOME\.local\bin` when that directory exists.

This allows newly installed Astral executables in the expected local binary directory to become discoverable during the same installer run.

For pytest, uv's tool executable directory must also be available through `PATH`. The script checks for the `pytest` command after installation and reports a failure if it cannot be discovered.

The script does not directly modify the persistent machine or user PATH settings. It refreshes the current PowerShell process environment using the existing environment values.

Check the installed commands after provisioning:

```powershell
Get-Command uv
Get-Command ty
Get-Command ruff
Get-Command pytest
```

Verify their versions:

```powershell
uv --version
ty --version
ruff --version
pytest --version
```

### 3.7 Installer error handling

The installer processes the Astral tools and pytest in separate error-handling blocks.

It records each operation as one of the following:

- `Already available`
- `Installed and verified`
- `Failed`

At the end, it displays an installation summary.

If one or more steps fail, the script exits with status code `1`. Otherwise, it reports that the Python tool checks completed.

Optional Ty completion failures are also recorded as failed steps when completion was requested.

The installer therefore attempts to process the remaining tools even when an earlier installation step fails, but a successful final exit requires all recorded steps to succeed.

## 4. Tool Responsibilities

### 4.1 uv — project and environment management

`uv` manages Python project workflows, virtual environments, dependencies, lockfiles, and isolated command-line tools.

Its project responsibilities include:

- Creating and maintaining the project's Python virtual environment.
- Resolving and synchronizing project dependencies.
- Maintaining the lockfile when the project uses one.
- Running project tools in the intended environment.
- Supporting reproducible development workflows across machines.

Typical commands include:

```powershell
uv --version
uv sync
uv run ruff check .
uv run ruff format --check .
```

Use `uv run` when a command should execute within the project's managed environment.

The standalone `ruff check .` command remains available when Ruff is already discoverable in the active environment.

The appropriate environment workflow depends on the repository's actual Python project metadata. Do not assume every Python directory already contains a `pyproject.toml`, `uv.lock`, or managed virtual environment.

**Configuration authority**

- `pyproject.toml` holds project metadata, dependency declarations, and supported tool configuration.
- `uv.lock`, when present, records resolved dependency versions for reproducibility.

These files have different responsibilities and are not interchangeable. The lockfile is managed by uv and should not be edited manually. <Cite refs={["turn299660search7","turn299660search6"]} />

### 4.2 ty — language server

`ty` supplies Python language-server functionality and type diagnostics.

The Neovim configuration uses the maintained `ty` server definition provided by `nvim-lspconfig`, with Neovim's native LSP configuration and activation APIs.

The upstream definition was inspected at:

```text
nvim-lspconfig/lsp/ty.lua
```

The installed definition specifies:

```lua
cmd = { "ty", "server" }
filetypes = { "python" }
root_markers = {
  "ty.toml",
  "pyproject.toml",
  "setup.py",
  "setup.cfg",
  "requirements.txt",
  ".git",
}
```

The language pack enables the server through:

```lua
vim.lsp.enable("ty")
```

The language pack must:

- Discover the `ty` executable through the active environment.
- Allow the project's virtual environment to supply the executable when appropriate.
- Avoid hardcoded installation paths.
- Avoid installing `ty` from Neovim.
- Produce diagnostics for deliberate source errors.
- Clear diagnostics after those errors are corrected.

The tested scenarios validated server discovery, activation, attachment, diagnostics, project-root detection, definition navigation, references, automatic completion, and hover.

Fresh-start attachment has also been verified.

Ty provides language-server features such as completion, navigation, references, and contextual information. <Cite refs={["turn299660search5"]} />

### 4.3 Ruff — native LSP linting

Ruff provides editor-side lint diagnostics through its native language server.

The integration uses the maintained Ruff server definition supplied by `nvim-lspconfig`.

The upstream definition was inspected at:

```text
nvim-lspconfig/lsp/ruff.lua
```

The installed definition specifies:

```lua
cmd = { "ruff", "server" }
filetypes = { "python" }
root_markers = {
  "pyproject.toml",
  "ruff.toml",
  ".ruff.toml",
  ".git",
}
```

The language pack enables Ruff through Neovim's native LSP API:

```lua
vim.lsp.enable("ruff")
```

Ruff and Ty are enabled independently. Both clients can attach to the same Python buffer.

Ruff's editor responsibilities include:

- Publishing lint diagnostics in Python buffers.
- Updating diagnostics when source code changes.
- Clearing diagnostics when reported violations are corrected.
- Following the project's Ruff configuration and applicable project root.

Standalone linting remains available:

```powershell
ruff check .
```

When Ruff is managed by the project through `uv`, use:

```powershell
uv run ruff check .
```

The runtime validation confirmed that Ruff publishes an `F841` diagnostic for an unused local variable and clears that diagnostic after the source is corrected and saved.

No separate `ruff-lsp` package or `nvim-lint` integration is required.

### 4.4 Ruff — formatting

Ruff formatting is integrated through Conform using the `ruff_format` formatter.

The formatter must be discoverable through the active environment. No executable path should be hardcoded.

The documented editor workflow is:

```vim
:Format
```

Formatting is explicit. Format-on-save remains disabled by default, and no LSP formatting fallback is introduced.

Where the project manages Ruff with `uv`, validate the formatter in that same project environment.

**Formatting separation is an explicit architectural requirement:**

- Ruff LSP handles editor lint diagnostics.
- Conform invokes `ruff_format` for formatting.
- Ruff LSP must not become the formatting provider.
- No LSP formatting fallback is enabled.
- Format-on-save remains disabled by default.

Adding Ruff LSP must not change the existing Conform configuration or transfer formatting responsibility to the language server.

### 4.5 pytest — test execution

pytest is the test runner used by the Python workflow.

The Windows installer makes the `pytest` CLI available as an isolated uv-managed tool. Projects may also declare pytest as a development dependency and install it into their own virtual environments.

These are separate installation choices:

| Installation | Invocation | Environment |
|---|---|---|
| Global uv tool | `pytest` | Isolated uv-managed tool environment |
| Project dependency | `python -m pytest` | Selected project Python environment |

The existing editor test mapping uses the selected Python interpreter:

```powershell
python -m pytest
```

Consequently, projects using that mapping must have pytest installed in the selected interpreter's environment.

For a uv-managed project, add pytest as a development dependency using the project's chosen dependency-group convention, then synchronize the environment.

For example:

```powershell
uv add --dev pytest
uv sync
```

The global uv-managed pytest installation is not a substitute for this project dependency when using `python -m pytest`.

### 4.6 Tree-sitter — syntax highlighting

Python reuses the existing Stage 08 Tree-sitter setup.

The Python parser is installed through the shared Tree-sitter infrastructure, and highlighting is enabled through the existing FileType autocmd.

The Python language pack must not:

- Install another copy of Tree-sitter.
- Introduce a separate parser installer.
- Trigger automatic parser installation.

Python parser installation and highlighting have been verified in the tested Windows environment.

## 5. Python Workflow Keymaps

The Python language pack provides buffer-local workflow mappings through the existing FileType autocmd.

The mappings are implemented in:

```text
lua/config/keymaps.lua
```

They do not install tools or change language-server, formatter, or Tree-sitter configuration.

| Mapping | Description | Command behavior |
|---|---|---|
| `<leader>cr` | Run file | Runs the current Python file with the selected Python interpreter |
| `<leader>ct` | Run tests | Runs `python -m pytest` with the selected Python interpreter |
| `<leader>cc` | Type check | Runs `ty check .` from the detected project root |
| `<leader>cl` | Lint file | Runs `ruff check` against the current file |

The mappings are buffer-local and registered for Python buffers. Their key choices are independent of Rust and C/C++ mappings that reuse some of the same leader keys.

### 5.1 Python interpreter resolution

The run-file and test mappings resolve the interpreter in this order:

1. The project virtual environment at `.venv`.
2. The virtual environment identified by `VIRTUAL_ENV`.
3. The system Python executable (`python` on Windows and `python3` on other platforms).

The project environment takes precedence over the active environment.

If neither environment is available, the mapping uses system Python and displays an informational notification. If no interpreter can be found, the workflow stops and reports an error.

The project interpreter paths are:

| Platform | Interpreter path |
|---|---|
| Windows | `.venv\Scripts\python.exe` |
| Unix-like | `.venv/bin/python` |

The mappings use the selected interpreter directly. They do not invoke `uv run`.

A project environment created and maintained by `uv` is supported when it uses the expected `.venv` layout.

`uv` remains the project and environment manager; interpreter selection in the editor is handled by the keymap implementation.

### 5.2 External tool resolution

The type-check and lint mappings resolve their executables independently through Neovim's `PATH` lookup.

- `<leader>cc` resolves `ty` and runs `ty check .` with the project root as its working directory.
- `<leader>cl` resolves `ruff` and runs `ruff check` against the absolute path of the current file.

These mappings do not select the Python interpreter and do not automatically invoke `uv run`.

If `ty` or Ruff is installed only inside a project environment, that environment's executable directory must be available on Neovim's `PATH`. Otherwise, install or expose the tools through the external tool-management workflow.

### 5.3 Project-root resolution

The keymap workflow searches upward from the current Python buffer for the nearest ancestor containing one of these markers:

- `pyproject.toml`
- `pytest.ini`
- `tox.ini`
- `setup.cfg`
- `setup.py`
- `requirements.txt`
- `Pipfile`
- `uv.lock`
- `poetry.lock`
- `.git`

If no marker is found, the current file's directory is used as the working directory.

This is the keymap workflow's root-detection policy. It is separate from the root-marker configuration used by the Ty and Ruff language-server definitions.

The three root resolvers have different responsibilities and may select different directories. Nested-project and monorepo behavior must be evaluated against the actual repository layout rather than assuming that all resolvers select the same root.

### 5.4 Terminal behavior

Python commands open in a bottom terminal split with a height of 12 lines.

The terminal is started with the detected project root as its working directory. The workflow requires a saved Python file for file-based operations.

The keymaps do not:

- Install dependencies.
- Create virtual environments.
- Modify project configuration.
- Synchronize project dependencies.

Those responsibilities remain with the external Python and uv workflows.

## 6. Dependencies

| Dependency | Purpose | Provisioning or ownership |
|---|---|---|
| Python | Python runtime | Existing system or project-managed Python installation |
| `uv` | Project, environment, dependency, and tool management | `scripts/windows/python.ps1` on Windows |
| `ty` | Language server and type diagnostics | `scripts/windows/python.ps1` on Windows |
| Ruff | CLI linting, native LSP diagnostics, and formatting | `scripts/windows/python.ps1` on Windows |
| `pytest` | Python test execution | Global uv tool and/or project development dependency |
| Neovim 0.12+ | Native LSP and configuration APIs | Neovim installation |
| `nvim-lspconfig` | Maintained Ty and Ruff server definitions | Neovim plugin configuration |
| Conform | Formatting integration | Neovim plugin configuration |
| `nvim-treesitter` | Python syntax highlighting | Existing shared parser infrastructure |

The Python installer does not install the Python runtime itself. Python must be available through the system or the project's chosen Python-version management workflow.

The installer provisions global CLI tools. Project dependencies remain controlled by each project's metadata and environment.

## 7. Tool Discovery

Check that the expected executables are available from PowerShell:

```powershell
Get-Command python
Get-Command uv
Get-Command ty
Get-Command ruff
Get-Command pytest
```

Check their versions:

```powershell
python --version
uv --version
ty --version
ruff --version
pytest --version
```

A command may be available globally or through the project's virtual environment. The effective executable must match the intended project workflow.

Do not hardcode machine-specific paths in the Neovim configuration.

If a tool is unavailable, report the missing dependency clearly and resolve it through the external installation workflow.

For pytest, distinguish between the global `pytest` executable and the module available to the selected Python interpreter:

```powershell
pytest --version
python -m pytest --version
```

The first checks the CLI command. The second checks whether pytest is installed in the selected interpreter.

## 8. Project Configuration

`pyproject.toml` is the authoritative location for project metadata and supported Python-tool configuration.

Depending on the project, it may contain:

- Python project metadata and dependency declarations.
- Ruff linting rules and formatting options.
- Ty configuration supported by the installed version.
- pytest configuration.
- Build-system configuration.

`uv.lock` records resolved dependency versions when the project maintains a lockfile.

Use:

```powershell
uv sync
```

to synchronize the environment with the project's declared dependencies and lockfile.

Do not duplicate project settings unnecessarily in Neovim Lua. The language pack should integrate the tools, not replace their native configuration mechanisms.

Do not assume every Python project uses the same Python version, dependency groups, or environment layout. Validate commands against the actual project metadata.

The globally installed pytest tool is managed separately from project dependencies and should not be treated as a project dependency recorded in `uv.lock`.

## 9. Validation Record

### 9.1 Project and toolchain validation

| Check | Result | Evidence |
|---|---|---|
| `uv` installation and discovery | Passed | Version 0.13.6 discovered |
| Temporary project initialization | Passed | Project metadata and virtual environment created |
| `uv sync` | Passed | Project environment synchronized |
| `uv run` tool execution | Passed | Ruff and Ty executed successfully |
| Project dependency installation | Passed | Ruff and Ty added as development dependencies |
| Lockfile synchronization | Passed | `uv sync --locked` recreated the environment successfully |
| Project-managed tool execution | Passed | Ruff 0.17.3 and Ty 0.0.95 executed from the project environment |

### 9.2 Language-server validation

| Check | Result | Evidence |
|---|---|---|
| Ty executable discovery | Passed | Server executable discovered in tested scenarios |
| Upstream Ty server definition | Passed | Installed `nvim-lspconfig` definition inspected |
| Upstream Ruff server definition | Passed | Installed `nvim-lspconfig` definition inspected |
| Native LSP activation and attachment | Passed | Ty and Ruff activated and attached to a Python buffer |
| Project-root detection | Passed | Ty reported the temporary project's root directory |
| Undefined-name diagnostics | Passed | Expected Ty diagnostic produced |
| Incompatible-type diagnostics | Passed | Expected Ty type diagnostic produced |
| Clean-source diagnostics | Passed | Ty diagnostics cleared after intentional errors were corrected |
| Automatic completion | Passed | Completion suggestions appeared while typing |
| Definition navigation (`gd`) | Passed | Jumped to the function definition |
| References (`gr`) | Passed | Reference navigation opened |
| Hover | Passed | `vim.lsp.buf.hover()` displayed the function signature |
| Ruff diagnostic publication | Passed | Ruff published an `F841` unused-variable diagnostic in Neovim |
| Ruff diagnostic clearing | Passed | Diagnostic disappeared after the unused variable was removed and the file was saved |
| Ty and Ruff coexistence | Passed | Both LSP clients attached to the same Python buffer |
| Fresh-start attachment | Passed | Both `ty` and `ruff` attached after a fresh Neovim startup |

### 9.3 Formatting and syntax validation

| Check | Result | Evidence |
|---|---|---|
| Ruff CLI linting | Passed | Standalone linting detected the expected violation |
| Ruff formatting through Conform | Passed | `ruff_format` workflow worked |
| Python Tree-sitter parser | Passed | Parser was installed and inspected successfully |
| Python Tree-sitter highlighting | Passed | Highlighting was active after restart and opening a Python file |

### 9.4 Python workflow validation

| Check | Result | Evidence |
|---|---|---|
| Run-file mapping (`<leader>cr`) | Passed | Executed the current Python file using system Python fallback |
| Test mapping (`<leader>ct`) | Passed | Ran the project's pytest suite successfully |
| Type-check mapping (`<leader>cc`) | Passed | Ran `ty check .` successfully |
| Lint mapping (`<leader>cl`) | Passed | Ran Ruff linting against the current Python file successfully |
| Interpreter fallback | Passed | Project and active virtual environments were absent; system Python was selected and reported |
| Workflow terminal | Passed | Commands ran in a terminal split using the detected project root |

The test-mapping result establishes that the tested project had pytest available to the selected interpreter. It does not establish that the globally installed uv-managed pytest tool is automatically available to every project interpreter.

These results describe the tested scenarios. They do not establish that every Python project layout or environment has been validated.

The `uv` results came from a temporary validation project. They establish that the tested workflow works, not that every project in the repository already has the required metadata or dependency declarations.

### 9.5 Out-of-scope checks

| Check | Status | Scope decision |
|---|---|---|
| Manual completion shortcut | Not configured | Shortcut configuration belongs to Stage 10, not the Python language pack |
| Python-specific smoke tests | Intentionally skipped | No Python-specific smoke suite is being added at this time |

Automatic completion has been validated. A manual completion shortcut is not a requirement for completing this language pack.

Python-specific smoke tests are intentionally excluded from the current validation scope. Their absence should not be represented as a passing test or as an implementation failure.

## 10. Validation Procedure

Run these checks from the relevant project directory.

### 10.1 Provision Windows command-line tools

Run the standalone installer:

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File ".\scripts\windows\python.ps1"
```

For a forced reinstall:

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File ".\scripts\windows\python.ps1" -Force
```

To configure optional Ty PowerShell completion:

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File ".\scripts\windows\python.ps1" -ConfigureTyCompletion
```

Verify the commands:

```powershell
Get-Command uv, ty, ruff, pytest
```

Then verify their versions:

```powershell
uv --version
ty --version
ruff --version
pytest --version
```

### 10.2 Verify the Python runtime

```powershell
python --version
```

Confirm that the interpreter is the intended system or project-managed Python runtime.

The Windows dependency installer does not provision Python itself.

### 10.3 Validate the project environment

For a project that uses uv and has the appropriate project metadata:

```powershell
uv sync
uv run ruff check .
```

When the project maintains a lockfile and a reproducible environment is required:

```powershell
uv sync --locked
```

Confirm that synchronization uses the project's dependency declarations and lockfile when present.

Do not create project metadata or a lockfile merely to make a test command pass.

### 10.4 Validate pytest availability

Check the globally installed CLI:

```powershell
pytest --version
```

Check pytest in the selected project interpreter:

```powershell
python -m pytest --version
```

If the editor test mapping uses `python -m pytest`, the second command must succeed with the same interpreter selected by the mapping.

For a uv-managed project, add pytest as a development dependency and synchronize the environment when required:

```powershell
uv add --dev pytest
uv sync
```

### 10.5 Validate standalone linting and formatting

Run Ruff linting:

```powershell
ruff check .
```

In Neovim, run:

```vim
:Format
```

Verify that formatting uses Ruff through Conform and does not depend on a hardcoded executable path.

Formatting must remain independent of Ruff's LSP diagnostic functionality.

### 10.6 Validate LSP diagnostics

1. Open a Python file in the intended project.
2. Confirm that `ty` starts and attaches.
3. Confirm that Ruff starts and attaches.
4. Introduce an undefined name and verify the Ty diagnostic.
5. Introduce an incompatible type and verify the Ty type diagnostic.
6. Introduce an unused local variable and verify the Ruff diagnostic.
7. Correct the intentional errors.
8. Confirm that the corresponding diagnostics clear.
9. Restart Neovim and verify that both servers attach again.

The diagnostic checks, project-root detection, initial attachment, diagnostic publication and clearing, and fresh-start attachment have passed in the tested scenarios.

### 10.7 Validate Tree-sitter

Confirm that the Python parser can be inspected and that highlighting is active in a Python buffer.

Reuse the existing Stage 08 configuration and parser installation.

### 10.8 Run repository checks

Run the repository's applicable syntax, formatting, and existing smoke-test commands when preparing a commit.

Python-specific smoke tests are intentionally skipped for now. Record actual results rather than inferring success from the absence of visible errors.

## 11. Implementation Boundaries

The Python language pack must preserve these architectural boundaries:

- `uv` manages Python projects, environments, dependencies, lockfiles, and isolated tools.
- `ty` provides language-server functionality and type diagnostics.
- Ruff provides standalone linting and editor lint diagnostics.
- Ruff's native LSP server must not take over formatting.
- Conform integrates formatting through `ruff_format`.
- pytest provides Python test execution.
- Neovim's native LSP client handles language-server communication.
- `nvim-lspconfig` provides the maintained Ty and Ruff server definitions.
- Tree-sitter reuses the existing parser infrastructure.
- External tools are installed and updated outside Neovim.
- Tool discovery must not rely on hardcoded machine-specific paths.
- Format-on-save remains disabled by default.
- LSP formatting fallback remains disabled.
- Python-specific smoke tests remain outside the current scope.
- Manual completion shortcut configuration remains outside Stage 13.

The Windows installer has its own boundaries:

- It supports Windows only.
- It installs `uv`, `ty`, and Ruff through their official Astral PowerShell installers.
- It installs pytest as an isolated uv-managed tool.
- It verifies installed commands and versions.
- It refreshes the current process PATH for tool discovery.
- It optionally configures Ty completion for PowerShell.
- It does not install Python itself.
- It does not create or synchronize project environments.
- It does not add project dependencies.
- It does not install or configure Neovim plugins.

The Python workflow mappings also have explicit boundaries:

- Mappings are buffer-local and registered for Python buffers.
- Run-file and test workflows use `.venv`, then `VIRTUAL_ENV`, then system Python.
- Type-check and lint workflows resolve `ty` and Ruff independently through `PATH`.
- Editor mappings do not invoke `uv run`.
- The test mapping uses `python -m pytest`; pytest must therefore be installed in the selected interpreter.
- Project-root detection for keymaps remains separate from LSP root detection.
- The mappings do not install tools, create environments, or modify project configuration.

## 12. Completion Criteria

Python support is complete for the defined Stage 13 scope.

The following behavior has been validated in the documented test environment:

- `uv` discovery and the intended project workflow work in the tested environment.
- Ty discovers the correct executable, starts, attaches, and uses the intended project root.
- Ty diagnostics are produced for intentional errors and cleared when the source is corrected.
- Ruff discovers the correct executable and publishes editor diagnostics.
- Ruff diagnostics clear when the reported violations are corrected.
- Both LSP servers attach after a fresh Neovim startup.
- Automatic completion works.
- Ruff CLI linting and Conform formatting work with the intended environment.
- Formatting remains separate from LSP diagnostics, with formatting fallback disabled.
- Python Tree-sitter highlighting works through the existing shared configuration.
- Run-file, test, type-check, and lint mappings work in the tested Windows environment.
- Interpreter selection follows the documented project `.venv`, `VIRTUAL_ENV`, and system fallback order.
- `ty` and Ruff are resolved independently through `PATH` by the workflow mappings.

The Windows installer provides a separate provisioning path for the required global CLI tools. Its responsibilities remain independent of Neovim startup and project-specific dependency management.

A Python-specific smoke-test suite is not a completion requirement under the current decision to skip it. Manual completion shortcut configuration is also not a Python language-pack completion requirement.

## 13. References

- [uv documentation](https://docs.astral.sh/uv/)
- [uv project documentation](https://docs.astral.sh/uv/guides/projects/)
- [uv tool management](https://docs.astral.sh/uv/concepts/tools/)
- [uv project synchronization](https://docs.astral.sh/uv/concepts/projects/sync/)
- [ty documentation](https://docs.astral.sh/ty/)
- [ty installation and shell completion](https://docs.astral.sh/ty/installation/)
- [ty language-server documentation](https://docs.astral.sh/ty/features/language-server/)
- [Ruff documentation](https://docs.astral.sh/ruff/)
- [Neovim LSP documentation](https://neovim.io/doc/user/lsp.html)
- [nvim-lspconfig](https://github.com/neovim/nvim-lspconfig)
- [Conform.nvim](https://github.com/stevearc/conform.nvim)
- [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter)

---

**Current status:** Python language support is complete for the defined Stage 13 scope.

**Validation status:** The tested uv project workflow, Ty language-server functionality and diagnostics, Ruff CLI linting, Ruff native LSP diagnostic publication and clearing, Ty and Ruff coexistence, fresh-start attachment, Ruff formatting through Conform, automatic completion, Tree-sitter highlighting, and all four Python workflow mappings passed in the documented test scenarios.

**Provisioning policy:** Windows command-line tools are installed through `scripts/windows/python.ps1`. The script installs `uv`, `ty`, and Ruff through their official Astral installers and installs pytest as an isolated uv-managed tool. Python itself and project-specific dependencies remain independently managed.

**Implementation policy:** Preserve the separation between project management, language-server functionality, linting, formatting, testing, and syntax highlighting. Neovim configures and uses available tools but never installs them. Project environments remain authoritative for project dependencies, including pytest when the editor invokes `python -m pytest`.
