# Markdown Linting

## 1. Overview

The HETFS Neovim configuration provides an on-demand Markdown linting integration using [markdownlint-cli2](https://github.com/DavidAnson/markdownlint-cli2).

The integration applies a centrally maintained Markdown quality baseline to documents inside and outside the Neovim configuration repository.

It supports two primary workflows:

- **Standalone linting:** Run `markdownlint-cli2` directly from a terminal.
- **Neovim linting:** Run `:MarkdownLint` against the current Markdown buffer, including unsaved changes.

The Neovim integration publishes structured lint results through Neovim's diagnostic API.

The design follows the project philosophy:

> Minimum installation. Compose the rest.

### Objectives

- Maintain one central Markdown linting policy.
- Support Markdown files across multiple projects.
- Lint unsaved buffer content without saving files.
- Produce structured JSON output for Neovim diagnostics.
- Preserve asynchronous execution.
- Reject stale results.
- Handle missing dependencies and execution failures explicitly.
- Avoid automatic linting and dependency installation.
- Keep linting independent of formatting and preview functionality.

## 2. Architecture

Markdown linting has four primary responsibilities:

1. **Configuration:** Defines the HETFS Markdown quality baseline.
2. **Execution:** Invokes markdownlint-cli2 using Node.js.
3. **Formatting:** Converts lint results into structured JSON.
4. **Diagnostics:** Converts JSON findings into Neovim diagnostics.

### Architecture diagram

```mermaid
flowchart TD
    User["User"]
    Config[".markdownlint-cli2.yaml"]
    Formatter["formatter.mjs"]
    CLI["markdownlint-cli2"]
    Node["Node.js"]
    Lua["lua/langs/markdown/lint.lua"]
    Buffer["Markdown Buffer"]
    Stdin["Buffer Content via stdin"]
    JSON["Structured JSON Results"]
    Diagnostic["vim.diagnostic"]

    User -->|Standalone command| CLI
    User -->|:MarkdownLint| Lua
    Config -->|Rules and formatter settings| CLI
    Formatter -->|Structured output| CLI
    Node --> CLI
    Lua -->|Resolve executable| Node
    Lua -->|Resolve CLI entry point| CLI
    Buffer --> Stdin
    Lua --> Stdin
    Stdin --> CLI
    CLI --> JSON
    JSON --> Lua
    Lua --> Diagnostic
```

### Component ownership

| Component | Responsibility |
|---|---|
| `.markdownlint-cli2.yaml` | Central lint configuration |
| `scripts/markdownlint/formatter.mjs` | Structured JSON formatter |
| `markdownlint-cli2` | Markdown lint engine |
| Node.js | JavaScript runtime |
| `lua/langs/markdown/lint.lua` | Neovim integration |
| `vim.diagnostic` | Diagnostic publication |
| `lua/config/keymaps.lua` | User-facing keymap registration |

The configuration, formatter, and Neovim integration have separate responsibilities. The formatter must not manage Neovim buffers, and the Neovim integration must not duplicate the Markdown linting rules.

## 3. Configuration

### 3.1 Central configuration

The central configuration file is:

```text
.markdownlint-cli2.yaml
```

It defines the HETFS Markdown quality baseline and is maintained in the root of the Neovim configuration repository.

The Neovim integration must resolve this file independently of the current working directory and the location of the Markdown buffer.

This distinction is important because Markdown files may belong to unrelated projects.

### 3.2 Configuration policy

The central configuration is the default policy for Markdown linting.

| Concern | Policy |
|---|---|
| Rule defaults | Enabled |
| Rule exceptions | Explicitly declared |
| Line length | Disabled |
| Heading validation | Enabled |
| List formatting | Consistent |
| Whitespace | Strictly validated |
| Fenced code blocks | Required |
| Code fence style | Backticks |
| Tables | Validated |
| Inline HTML | Permitted |
| JSON output | Required |

The configuration uses the `config` section for markdownlint rules and top-level CLI2 options for execution and output formatting.

### 3.3 Structured output configuration

The configuration includes:

```yaml
noBanner: true
noProgress: true
showFound: false

outputFormatters:
  - - ./scripts/markdownlint/formatter.mjs
```

The custom formatter is part of the linting integration contract. Neovim expects structured JSON rather than the default human-readable CLI summary.

The formatter path is relative to the configuration file. Consequently, the central configuration must be resolved and passed explicitly when linting documents outside the repository.

### 3.4 Configuration resolution

Configuration resolution and project-root resolution are separate operations.

**Configuration path**

Resolves the centrally maintained `.markdownlint-cli2.yaml` file.

**Project root**

Determines the working directory used by the lint process.

The Markdown file's directory must not be assumed to contain the central configuration.

The following PowerShell example demonstrates explicit configuration selection:

```powershell
$config = "C:\Users\Administrator\Desktop\nvim-config\.markdownlint-cli2.yaml"
$file = "C:\Users\Administrator\Desktop\myTest\Test-markdowon.md"

markdownlint-cli2 --config $config $file
```

This allows the central configuration to be applied to a Markdown document outside the configuration repository.

## 4. Execution architecture

### 4.1 Standalone execution

Users can invoke the CLI directly:

```powershell
markdownlint-cli2 path\to\document.md
```

When operating outside the configuration repository, explicitly provide the central configuration:

```powershell
markdownlint-cli2 --config $config $file
```

The standalone workflow uses the same lint rules and custom formatter as the Neovim integration. This keeps terminal and editor linting consistent when both use the central configuration.

### 4.2 Neovim execution

The Neovim integration is implemented in:

```text
lua/langs/markdown/lint.lua
```

The module exposes:

- `M.lint(bufnr)`
- `M.clear(bufnr)`
- `M.setup()`

The primary user-facing command is:

```vim
:MarkdownLint
```

Linting is manual and on demand. The integration does not automatically lint when a buffer opens, changes, or is saved.

### 4.3 Executable resolution

The integration checks for both:

- `node`
- `markdownlint-cli2`

It resolves executable paths through Neovim's `vim.fn.exepath()`.

The implementation locates the markdownlint-cli2 Node.js entry point and executes it through Node.js. This avoids depending on shell-specific command wrappers.

If Node.js, the CLI executable, or the expected entry point is unavailable, the integration reports an actionable error.

No dependency is installed automatically.

## 5. Unsaved-buffer support

The integration uses standard input rather than relying exclusively on the Markdown file stored on disk.

This allows linting to reflect unsaved changes in the current buffer.

The execution process is:

1. Validate the buffer.
2. Read its current contents.
3. Preserve its end-of-file newline state.
4. Pass the contents through standard input.
5. Run markdownlint-cli2.
6. Decode the structured results.
7. Publish diagnostics.

The buffer is never saved automatically.

### Buffer-content handling

The implementation obtains buffer contents using:

```lua
local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
local content = table.concat(lines, "\n")

if vim.bo[bufnr].endofline then
  content = content .. "\n"
end
```

The `endofline` option is respected when constructing the standard-input content.

This avoids requiring a disk write before linting.

## 6. JSON formatter

The custom formatter is located at:

```text
scripts/markdownlint/formatter.mjs
```

Its responsibility is to produce structured lint findings that the Neovim integration can consume.

### 6.1 Output contract

The formatter output is expected to be a JSON array.

Each finding follows the markdownlint result structure, including fields such as:

| Field | Purpose |
|---|---|
| `fileName` | File associated with the finding |
| `lineNumber` | One-based line number |
| `column` | One-based column, when available |
| `length` | Finding length, when available |
| `severity` | Finding severity |
| `ruleNames` | Rule identifiers and aliases |
| `ruleDescription` | Human-readable rule description |
| `errorDetail` | Additional rule-specific information |
| `errorContext` | Relevant source context |

Example:

```json
[
  {
    "fileName": "README.md",
    "lineNumber": 9,
    "column": 1,
    "length": 2,
    "severity": "error",
    "ruleNames": ["MD018", "no-missing-space-atx"],
    "ruleDescription": "No space after hash on atx style heading",
    "errorDetail": null,
    "errorContext": "#bad header"
  }
]
```

This example illustrates the expected result structure; it is not a requirement to reproduce a particular finding.

### 6.2 Output separation

JSON output is a machine-readable interface.

Human-readable banners, progress messages, and diagnostic summaries must not be mixed into the JSON payload consumed by Neovim.

The formatter and CLI configuration must preserve this contract.

### 6.3 Empty results

A successful lint operation with no findings must produce an empty JSON array:

```json
[]
```

An empty array is a valid result. It must clear previously published Markdown lint diagnostics for the buffer.

### 6.4 Formatter failures

The integration must distinguish between:

- Invalid JSON.
- Missing formatter.
- Missing configuration.
- CLI execution failure.
- Valid JSON containing lint findings.

A formatter failure must never be interpreted as a clean lint result.

## 7. Diagnostic integration

The integration publishes results using:

```lua
vim.diagnostic.set(namespace, bufnr, diagnostics)
```

The namespace is created once:

```lua
local namespace = vim.api.nvim_create_namespace("markdownlint-cli2")
```

This isolates Markdown lint diagnostics from other diagnostic providers.

### 7.1 Diagnostic mapping

The integration converts markdownlint results into Neovim diagnostic objects.

| markdownlint field | Neovim field |
|---|---|
| `lineNumber` | `lnum` |
| `column` | `col` |
| `length` | `end_col` |
| `severity` | `severity` |
| `ruleNames[1]` | `code` |
| `ruleDescription` | `message` |
| `errorDetail` | Additional message detail |
| `errorContext` | Additional message context |

markdownlint reports one-based line and column positions. Neovim diagnostics use zero-based positions.

The integration performs the required conversion and bounds-checks positions against the current buffer.

### 7.2 Severity mapping

| markdownlint severity | Neovim severity |
|---|---|
| `error` | `vim.diagnostic.severity.ERROR` |
| `warning` | `vim.diagnostic.severity.WARN` |

Unknown or absent severity values must be handled consistently with the integration's fallback policy.

### 7.3 Diagnostic clearing

The integration exposes:

```lua
M.clear(bufnr)
```

This operation:

- Invalidates any outstanding request for the buffer.
- Removes diagnostics belonging to the Markdown lint namespace.

It does not clear diagnostics from unrelated providers.

## 8. Asynchronous execution and stale-result protection

Linting runs asynchronously using `vim.system()`.

This prevents the editor from blocking while markdownlint-cli2 processes the document.

Multiple lint requests can occur for the same buffer. A previous request must not overwrite the results of a newer request.

### 8.1 Request tracking

The integration maintains:

- A request identifier for each buffer.
- A monotonically increasing request counter.
- The buffer's `changedtick` when the request begins.

Before publishing results, it verifies:

1. The buffer still exists.
2. The request is still the latest request for that buffer.
3. The buffer has not changed since the request started.

If any check fails, the result is discarded.

### 8.2 Execution-flow diagram

```mermaid
flowchart TD
    Start["User runs :MarkdownLint"]
    Validate["Validate buffer and filetype"]
    Dependencies["Resolve Node.js and CLI"]
    Config["Resolve central configuration"]
    Content["Read current buffer content"]
    Request["Register request ID and changedtick"]
    Execute["Run markdownlint-cli2 asynchronously"]
    Result["Receive process result"]
    Buffer["Is buffer still valid?"]
    Latest["Is this the latest request?"]
    Tick["Has changedtick remained unchanged?"]
    Exit["Check process exit code"]
    Decode["Decode JSON output"]
    Diagnostics["Build Neovim diagnostics"]
    Publish["Publish diagnostics"]
    Discard["Discard stale result"]
    Failure["Report execution or output error"]

    Start --> Validate
    Validate -->|Valid| Dependencies
    Validate -->|Invalid| Failure
    Dependencies -->|Available| Config
    Dependencies -->|Missing| Failure
    Config --> Content
    Content --> Request
    Request --> Execute
    Execute --> Result
    Result --> Buffer
    Buffer -->|No| Discard
    Buffer -->|Yes| Latest
    Latest -->|No| Discard
    Latest -->|Yes| Tick
    Tick -->|Changed| Discard
    Tick -->|Unchanged| Exit
    Exit -->|0 or 1| Decode
    Exit -->|Other| Failure
    Decode -->|Valid JSON| Diagnostics
    Decode -->|Invalid JSON| Failure
    Diagnostics --> Publish
```

### 8.3 Invalid buffer handling

The integration checks that the buffer:

- Exists.
- Is loaded.
- Has the `markdown` filetype.

Invalid buffers and non-Markdown buffers are rejected before execution.

### 8.4 Buffer lifecycle

A `BufWipeout` autocmd removes outstanding request state for the buffer.

This prevents requests associated with destroyed buffers from being treated as current.

## 9. Exit-code handling

markdownlint-cli2 uses different exit codes for clean execution, lint findings, and execution failures.

The integration accepts:

| Exit code | Interpretation | Handling |
|---|---|---|
| `0` | Lint completed without errors | Decode and publish results |
| `1` | Lint completed with findings | Decode and publish findings |
| Other | Execution failure | Report an error |

Exit code `1` must not be treated as a process-launch failure.

Lint findings are expected results, not exceptional execution failures.

## 10. Dependency management

Markdown linting requires:

| Dependency | Purpose |
|---|---|
| Node.js | JavaScript runtime |
| markdownlint-cli2 | Markdown lint engine |
| `formatter.mjs` | Structured JSON formatter |

The CLI and formatter are external dependencies of the Neovim integration. They are not Neovim plugins.

### Dependency policy

- No Mason integration.
- No automatic npm installation.
- No automatic downloads.
- No implicit `npx` installation.
- No silent dependency upgrades.
- Explicit dependency verification.
- Explicit installation through the documented Windows dependency workflow.

The Windows dependency module is:

```text
scripts/windows/11-markdown-deps.ps1
```

It belongs to the numbered dependency modules coordinated by:

```text
scripts/windows/bootstrap.ps1
```

The module is responsible for provisioning the Markdown CLI dependencies. The standalone `formatter.mjs` remains a project-owned integration component rather than an independently installed Neovim plugin.

## 11. User workflow

### 11.1 Standalone workflow

```powershell
$config = "C:\Users\Administrator\Desktop\nvim-config\.markdownlint-cli2.yaml"
$file = "C:\Users\Administrator\Desktop\myTest\Test-markdowon.md"

markdownlint-cli2 --config $config $file
```

This workflow applies the central HETFS Markdown rules to an external Markdown file.

### 11.2 Neovim workflow

Open a Markdown file and execute:

```vim
:MarkdownLint
```

The integration reads the current buffer, including unsaved changes, and publishes the results through Neovim's diagnostic interface.

### 11.3 Workflow characteristics

| Feature | Behavior |
|---|---|
| Trigger | Manual |
| Input | Current Markdown buffer |
| Unsaved changes | Supported |
| Execution | Asynchronous |
| Output | Structured JSON |
| Diagnostics | `vim.diagnostic` |
| Automatic saving | Disabled |
| Automatic installation | Disabled |
| Automatic lint-on-save | Disabled |

## 12. Testing and verification

Testing covers two separate areas: standalone CLI behavior and Neovim integration behavior.

### 12.1 Standalone verification

The following scenarios have been verified:

| Scenario | Result |
|---|---|
| Lint Markdown inside the configuration repository | Passed |
| Lint Markdown outside the configuration repository | Passed |
| Explicit central configuration using `--config` | Passed |
| Structured JSON output | Passed |
| Findings returned for invalid Markdown | Passed |
| Expected exit code `1` for lint findings | Passed |

The external test document used was:

```text
C:\Users\Administrator\Desktop\myTest\Test-markdowon.md
```

The test confirmed that the central configuration can be applied to documents outside the Neovim configuration directory.

The observed findings included:

- MD025: Multiple top-level headings.
- MD009: Trailing spaces.
- MD018: Missing space after an ATX heading marker.

The initial standalone invocation without the explicit configuration also reported MD013 line-length findings. Those findings were absent when the central configuration was loaded because that rule is intentionally disabled.

### 12.2 Neovim integration verification

The following scenarios define the integration test requirements:

| Test | Expected behavior |
|---|---|
| Valid Markdown buffer | Lint executes |
| Non-Markdown buffer | Request rejected |
| Invalid buffer | Request rejected |
| Unsaved buffer changes | Current content is linted |
| Buffer with no findings | Previous diagnostics cleared |
| Buffer with findings | Diagnostics published |
| Exit code `1` | Findings decoded successfully |
| Missing Node.js | Actionable error |
| Missing markdownlint-cli2 | Actionable error |
| Missing entry point | Actionable error |
| Invalid JSON | Formatter/output error |
| Changed buffer during execution | Result discarded |
| Superseded request | Older result discarded |
| Wiped buffer | Request state cleaned up |

The smoke test remains paused. This test matrix documents expected coverage; it does not authorize resuming or executing the smoke test.

### 12.3 Test boundaries

Standalone verification and Neovim integration verification are separate.

A successful standalone CLI test does not, by itself, prove that unsaved-buffer handling, asynchronous execution, stale-result protection, or diagnostic publication works correctly.

Each layer must be validated through its own tests.

## 13. Error handling

The integration should provide actionable messages for the following situations:

| Condition | Expected response |
|---|---|
| Node.js unavailable | Report missing Node.js |
| CLI unavailable | Report missing markdownlint-cli2 |
| Entry point unavailable | Report missing CLI entry point |
| Configuration unavailable | Report configuration resolution failure |
| Process cannot start | Report process-launch failure |
| Unsupported exit code | Report execution failure |
| Invalid JSON | Report output decoding failure |
| Invalid buffer | Warn and stop |
| Non-Markdown buffer | Warn and stop |

Error messages should identify the failing component without exposing unnecessary internal implementation details.

## 14. Design constraints

The following constraints are intentional and should remain part of the architecture.

### Centralized policy

The HETFS Markdown baseline is maintained centrally.

External Markdown files must not require a local copy of the configuration simply to use the default linting policy.

### Separation of concerns

Markdown linting must remain separate from:

- Markdown formatting.
- Markdown rendering.
- Browser preview.
- Tree-sitter parsing.
- LSP diagnostics.

These features may operate on the same Markdown buffers, but they have distinct responsibilities and configuration.

### No automatic behavior

Linting remains explicitly user-triggered.

No automatic linting, automatic saving, or dependency installation should be introduced without a separate architectural decision.

### Reliable asynchronous behavior

Request identifiers, `changedtick` validation, buffer validity checks, and cleanup are part of the integration's correctness contract.

They should not be removed as part of a simplification.

## 15. Acceptance criteria

Markdown linting acceptance is based on implementation and independently verified behavior.

| Requirement | Status |
|---|---|
| Central Markdown lint configuration exists | Implemented |
| Custom JSON formatter is configured | Implemented |
| Standalone linting works inside the configuration repository | Verified |
| Standalone linting works outside the configuration repository | Verified |
| Explicit central configuration loading works | Verified |
| Structured JSON output is verified | Verified |
| Lint findings are returned with the expected exit code | Verified |
| Neovim integration supports stdin-based buffer linting | Implemented; integration verification tracked separately |
| Neovim diagnostics use a dedicated namespace | Implemented; integration verification tracked separately |
| Asynchronous execution is supported | Implemented; integration verification tracked separately |
| Stale-result protection is implemented | Implemented; integration verification tracked separately |
| Invalid buffers are handled safely | Implemented; integration verification tracked separately |
| Automatic linting is disabled | Implemented |
| Automatic dependency installation is disabled | Implemented |

The status distinctions are intentional. Standalone cross-project behavior is confirmed, while the Neovim integration's individual runtime scenarios remain separate verification requirements. No pending test should be reported as passed without independent evidence.

## 16. References

- [markdownlint](https://github.com/DavidAnson/markdownlint)
- [markdownlint-cli2](https://github.com/DavidAnson/markdownlint-cli2)
- [markdownlint-cli2 v0.24.0](https://github.com/DavidAnson/markdownlint-cli2/tree/v0.24.0)
- [Neovim diagnostic API](https://neovim.io/doc/user/diagnostic.html)
- [Neovim Lua API — `vim.system()`](https://neovim.io/doc/user/lua.html#vim.system())

---

**Document status:** Markdown linting implementation documented; standalone verification confirmed and Neovim integration verification tracked separately.

**Project stage:** Stage 13 — Language Packs.

**Implementation policy:** Preserve verified behavior, maintain clear dependency ownership, and avoid unnecessary architectural changes.
