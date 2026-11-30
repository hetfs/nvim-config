# Markdown Support

## 1. Overview

This document defines the architecture, implementation, dependencies, workflows, compatibility requirements, and maintenance expectations for Markdown support in `nvim-config`.

Markdown is implemented as a language pack that combines Neovim's native capabilities with explicitly managed external tools and independently maintained plugins.

The implementation follows the project's core philosophy:

> Minimum installation. Compose the rest.

The objective is to provide a reliable Markdown authoring environment without making rendering plugins, external diagram tools, or optional extensions mandatory for ordinary Markdown editing.

This document serves as:

- The architectural specification for Markdown support.
- A reference for implementation ownership and integration boundaries.
- A description of external dependencies and their management.
- A record of accepted and optional Markdown tooling.
- A compatibility and regression-testing contract.
- A maintenance reference for future changes.

It documents the existing implementation and its accepted architecture. It does not authorize unrelated changes or reopen completed implementation stages.

## 2. Scope and implementation status

### 2.1 Core Markdown support

Stage 13 — Language Packs is complete.

Markdown is implemented as a root-level language pack:

`lua/langs/markdown.lua`

The language registry discovers and initializes root-level language packs under `lua/langs/`. Markdown does not require a separate user-controlled activation setting.

| Capability | Implementation | Status |
|---|---|---|
| Language-pack registration | `lua/langs/markdown.lua` | Implemented |
| Language-pack discovery | Shared language registry | Implemented |
| Tree-sitter | `markdown` and `markdown_inline` | Implemented |
| Language server | Marksman | Implemented |
| Formatting | Prettier through Conform | Implemented |
| Linting | `markdownlint-cli2` | Implemented |
| Table of contents | `@frat/markdown-toc` | Implemented |
| Dedicated Mermaid command | Markdown-specific Lua integration | Implemented |
| Default Markdown renderer | `md-render.nvim` | Accepted |
| Windows Markdown CLI dependencies | `scripts/windows/11-markdown-deps.ps1` | Implemented and tested |

The implementation and integration work listed above has been reported as completed and tested in the target Windows environment.

This status does not imply that every optional extension, operating system, terminal emulator, or Markdown rendering edge case has been validated.

### 2.2 Rendering and optional extensions

| Component | Role | Admission status |
|---|---|---|
| `delphinus/md-render.nvim` | Default terminal-native Markdown renderer | Accepted |
| `MeanderingProgrammer/render-markdown.nvim` | Alternative in-buffer renderer | Optional |
| `iamcco/markdown-preview.nvim` | Browser-based Markdown preview | Optional |
| Mermaid | Baseline diagram format | Implemented |
| D2 | Additional diagram format | Optional |
| archDraw | Specialized infrastructure-diagram format | Optional |
| BudouX | Japanese phrase segmentation | Optional |

Optional components remain independent of core Markdown editing.

Their presence in this document does not mean they are installed, enabled, or required.

### 2.3 Compatibility maintenance

The following areas remain explicit compatibility and regression-testing concerns:

- Marksman behavior with Markdown documents.
- CommonMark syntax and soft-break behavior.
- Paragraph continuation inside list items.
- Paragraph continuation inside blockquotes.
- CJK-aware paragraph joining.
- CJK-aware line wrapping.
- Japanese kinsoku behavior.
- Mixed CJK and Latin text.

These are ongoing maintenance concerns. They do not change the completed status of Stage 13.

## 3. Design principles

### 3.1 Native-first integration

Prefer Neovim's native functionality when it provides the required behavior.

The Markdown implementation uses:

- Native LSP APIs.
- Shared Tree-sitter integration.
- Native diagnostic APIs.
- Native user commands.
- Native asynchronous process execution.
- Existing shared formatting infrastructure.

Plugins and external tools provide capabilities that justify their additional dependencies.

### 3.2 Explicit component ownership

Each component has a defined responsibility.

| Responsibility | Owner |
|---|---|
| Language-pack discovery and initialization | `lua/langs/init.lua` |
| Markdown integration coordination | `lua/langs/markdown.lua` |
| Markdown LSP configuration | `lua/lsp/servers/marksman.lua` |
| Parser registration and installation | Shared Tree-sitter integration |
| Formatting selection | Language-pack metadata and shared formatter infrastructure |
| Linting | `lua/langs/markdown/lint.lua` |
| TOC generation | `lua/langs/markdown/toc.lua` |
| Dedicated Mermaid rendering | `lua/langs/markdown/mermaid.lua` |
| Default in-editor rendering | `lua/plugins/md-render.lua` |
| User-facing mappings | `lua/config/keymaps.lua` |
| Windows Markdown CLI dependencies | `scripts/windows/11-markdown-deps.ps1` |

Do not introduce duplicate configuration ownership for an existing responsibility.

### 3.3 Explicit dependency management

Neovim must not silently install external executables or optional tools.

External dependencies are managed outside the Neovim plugin configuration.

The implementation must:

- Detect missing executables.
- Report actionable errors.
- Avoid implicit installation.
- Keep optional dependencies optional.
- Avoid changing persistent system configuration without an explicit decision.

### 3.4 Independent workflows

Editing, formatting, linting, TOC generation, diagram rendering, and preview rendering are separate workflows.

A failure in an optional rendering dependency must not prevent ordinary Markdown editing.

A successful language-server attachment does not prove that rendering works. Successful Markdown rendering does not prove that linting or formatting is correctly configured.

### 3.5 Preserve unsaved content

Commands that operate on the current Markdown document must use current buffer contents when their workflow requires it.

They must not silently save the document or discard unsaved changes.

### 3.6 Explicit activation

Formatting, linting, TOC generation, Mermaid rendering, and Markdown preview remain explicit operations.

Automatic linting, automatic TOC generation, automatic Mermaid rendering, and automatic preview activation are not part of the default workflow.

## 4. Architecture

### 4.1 Repository structure

The principal Markdown-related files are organized as follows:

```text
nvim-config/
├── .markdownlint-cli2.yaml
│
├── lua/
│   ├── config/
│   │   └── keymaps.lua
│   │
│   ├── langs/
│   │   ├── init.lua
│   │   ├── markdown.lua
│   │   └── markdown/
│   │       ├── lint.lua
│   │       ├── toc.lua
│   │       └── mermaid.lua
│   │
│   ├── lsp/
│   │   └── servers/
│   │       └── marksman.lua
│   │
│   └── plugins/
│       ├── md-render.lua
│       └── treesitter.lua
│
├── scripts/
│   ├── markdownlint/
│   │   ├── formatter.mjs
│   │   └── validate-config.mjs
│   │
│   └── windows/
│       └── 11-markdown-deps.ps1
│
└── docs/
    └── architecture/
        ├── markdown-support.md
        ├── markdown-linting.md
        └── mdx-support.md
```

This tree identifies the principal Markdown-related files. It does not represent every shared module used by the language registry, formatter resolver, plugin manager, or Tree-sitter infrastructure.

### 4.2 Language-pack coordinator

The entry point is:

`lua/langs/markdown.lua`

It declares Markdown-specific metadata and initializes Markdown integrations.

Its responsibilities include:

- Formatter metadata.
- Primary Tree-sitter parser metadata.
- Additional parser dependencies.
- Markdown-specific integration initialization.

The pack initializes the Markdown-specific LSP, linting, TOC, and Mermaid functionality through the existing shared architecture.

It does not own the implementation of shared LSP, formatting, or Tree-sitter infrastructure.

### 4.3 Language-pack discovery

The language registry is:

`lua/langs/init.lua`

It discovers root-level language-pack files under `lua/langs/`, excludes its own `init.lua` entry point, loads the discovered packs, and invokes their setup functions.

Markdown does not use `lua/config/languages.lua` as a pack activation mechanism.

The registry's discovery behavior must remain the source of truth. Do not document per-pack enable/disable settings unless that architecture is deliberately changed and implemented.

### 4.4 Shared infrastructure boundaries

The Markdown pack contributes language-specific metadata to shared infrastructure.

It must not introduce another:

- Formatter resolver.
- Parser installer.
- LSP coordinator.
- Plugin loader.

Only metadata consumed by the existing shared infrastructure should be added to the language pack.

Parser metadata distinguishes the primary parser from additional parser dependencies. Do not introduce new metadata fields, such as `executables` or `servers`, without a validated shared consumer and a separate architectural decision.

## 5. Markdown specifications and compatibility

### 5.1 CommonMark

CommonMark defines the portable Markdown syntax baseline.

Reference: https://spec.commonmark.org/current/

Compatibility fixtures should cover:

- ATX and setext headings.
- Paragraphs.
- Soft and hard line breaks.
- Thematic breaks.
- Ordered and unordered lists.
- Nested lists.
- List-item continuation paragraphs.
- Blockquotes and nested blockquotes.
- Blockquote continuation paragraphs.
- Indented and fenced code blocks.
- Inline code.
- Emphasis and strong emphasis.
- Links and images.
- Autolinks.
- Raw HTML.
- Backslash escapes.
- Character references.

CommonMark behavior must be tested independently from GitHub Flavored Markdown extensions.

### 5.2 GitHub Flavored Markdown

GitHub Flavored Markdown (GFM) extends CommonMark.

Reference: https://github.github.com/gfm/

GFM is the default authoring profile for repository documentation.

Additional compatibility fixtures should cover:

- Tables.
- Task lists.
- Strikethrough.
- Bare URL autolinks.
- Bare email autolinks.
- GFM-specific raw HTML filtering.

A renderer's support for CommonMark must not automatically be interpreted as complete GFM support. Likewise, a successful GFM rendering test does not replace validation against the CommonMark specification.

### 5.3 Separate specification fixtures

Maintain separate fixture groups for:

1. CommonMark.
2. GFM.
3. CJK behavior.
4. Renderer-specific behavior.
5. Linting.
6. MDX.

This separation makes failures easier to identify. A GFM extension failure should not be confused with a CommonMark parsing failure, and a renderer-specific layout issue should not be reported as an LSP failure.

### 5.4 Soft-break behavior

A soft break occurs when a source line ends without an explicit hard-break marker.

Tests should cover:

- Consecutive lines in a paragraph.
- Paragraph boundaries.
- Explicit hard breaks.
- Soft breaks inside list items.
- Soft breaks inside blockquotes.
- Soft breaks in mixed CJK and Latin text.

A visual line wrap must not be mistaken for a source-level paragraph break.

### 5.5 List-item continuation

Markdown list items can contain multiple paragraphs and nested block structures.

Compatibility tests should cover:

- Continuation lines belonging to the same paragraph.
- Continuation paragraphs inside a list item.
- Nested lists.
- Nested blockquotes.
- Fenced code blocks inside list items.
- Blank lines that separate blocks.
- Ordered and unordered list combinations.

The renderer must not incorrectly detach continuation content from its parent list item.

### 5.6 Blockquote continuation

Blockquotes can contain multiple paragraphs, nested blockquotes, lists, and code blocks.

Tests should cover:

- Consecutive quoted lines.
- Paragraph continuation.
- Multiple paragraphs within a blockquote.
- Nested blockquotes.
- Lists inside blockquotes.
- Blockquotes inside list items.
- Blank lines and block boundaries.

Continuation behavior must be checked against the intended Markdown syntax, not inferred from indentation alone.

### 5.7 CJK paragraph joining

CJK text requires careful treatment because Japanese and Chinese writing commonly do not use spaces between adjacent characters.

The renderer must not introduce unintended spaces when joining source lines that belong to the same paragraph.

Test at least:

- Japanese text.
- Simplified Chinese text.
- Traditional Chinese text.
- Mixed CJK and Latin text.
- CJK text containing punctuation.
- CJK text containing inline code and links.
- CJK text with source-level soft breaks.
- CJK text with explicit paragraph boundaries.

The expected behavior must distinguish a semantic paragraph break from a source line break.

### 5.8 CJK-aware line wrapping

Line wrapping must account for CJK character boundaries and punctuation behavior.

Tests should cover:

- Japanese and Chinese text.
- Mixed-width Latin and CJK text.
- Long unbroken CJK sequences.
- Inline code and links.
- Opening and closing punctuation.
- Narrow terminal widths.
- Terminal resizing.
- Different font and terminal-cell-width conditions where applicable.

### 5.9 Kinsoku behavior

Japanese typography uses kinsoku rules to restrict certain punctuation at line boundaries.

The rendering compatibility contract should document and test:

- Opening punctuation that should not appear at the end of a line.
- Closing punctuation that should not appear at the beginning of a line.
- Small kana and other characters with line-boundary restrictions.
- Mixed Japanese and Latin text.
- Narrow display widths.

The implementation must not claim complete Japanese typographic conformance without a defined test corpus and verified results.

### 5.10 Marksman responsibility boundary

Marksman provides Markdown language intelligence.

It is not the CommonMark specification, the Markdown parser, or the Markdown renderer.

Marksman validation should focus on:

- Server executable detection.
- Server configuration.
- Attachment to Markdown buffers.
- Link navigation.
- Heading navigation.
- References and document relationships where supported.
- Diagnostics.
- Workspace and root detection behavior.

CommonMark, GFM, CJK joining, and visual wrapping must be validated through the appropriate parser and renderer workflows.

## 6. Tree-sitter integration

### 6.1 Parser responsibilities

Markdown uses two Tree-sitter parsers:

| Parser | Responsibility |
|---|---|
| `markdown` | Markdown block structure |
| `markdown_inline` | Inline Markdown syntax |

The primary parser mapping is:

```lua
markdown = "markdown"
```

The additional parser dependency is:

```lua
markdown = {
  "markdown_inline",
}
```

### 6.2 Shared parser infrastructure

The language pack supplies parser metadata to the shared Tree-sitter integration.

The shared integration owns:

- Collecting parser mappings from discovered language packs.
- Validating parser metadata.
- Registering filetype-to-parser mappings.
- Checking parser availability.
- Installing missing parsers through the configured Tree-sitter plugin workflow.
- Starting highlighting when the primary parser is available.
- Tracking parser installation requests to avoid duplicate work.

The Markdown pack must not introduce a separate parser installation mechanism.

### 6.3 Parser dependencies

`markdown_inline` is an additional parser dependency.

It is installed for Markdown support but is not registered as the primary parser for the Markdown buffer.

This distinction must be preserved when modifying language-pack metadata.

### 6.4 Validation

Verify:

- Both parser names resolve correctly.
- The primary parser is registered for Markdown.
- The additional parser is installed.
- Markdown highlighting works.
- Inline Markdown syntax is parsed correctly.
- Fenced code blocks are recognized.
- Missing parser installations produce actionable diagnostics.

Tree-sitter parser installation and rendering are separate workflows. A successful parser installation does not prove that a Markdown renderer supports the same syntax.

## 7. Markdown language server

### 7.1 Marksman

Marksman is the selected Markdown language server.

Repository: https://github.com/artempyanykh/marksman

Its responsibilities include Markdown language intelligence, document navigation, link-related features, and diagnostics supported by the server.

It does not replace Tree-sitter, Prettier, markdownlint, or the Markdown renderer.

### 7.2 Native LSP configuration

The server configuration is located at:

`lua/lsp/servers/marksman.lua`

It uses Neovim's native APIs:

- `vim.lsp.config()`
- `vim.lsp.enable()`

The executable is resolved through:

```lua
vim.fn.exepath("marksman")
```

The server command uses:

```lua
cmd = {
  marksman,
  "server",
}
```

The configured filetype is `markdown`.

The root markers are:

- `.marksman.toml`
- `.git`

The server is configured only when the executable is available.

### 7.3 Dependency management

Marksman is an external executable.

It is not installed by the Markdown language pack or by Neovim's plugin manager.

The executable must be installed and available on Neovim's `PATH`.

Missing Marksman must not be represented as successful server startup.

### 7.4 Validation

Verify:

- Executable detection.
- Server configuration.
- Server startup.
- Markdown buffer attachment.
- Link navigation.
- Heading navigation.
- Diagnostics.
- Workspace root behavior.
- Behavior when Marksman is unavailable.

Use the current native LSP architecture. Do not introduce the legacy `require("lspconfig")` setup pattern into the server implementation.

## 8. Markdown formatting

### 8.1 Prettier

Prettier is the selected Markdown formatter.

Reference: https://prettier.io/docs

The Markdown language pack declares:

```lua
formatters = {
  markdown = { "prettier" },
}
```

Formatting is integrated through the existing Conform infrastructure.

### 8.2 Formatting policy

The default workflow is manual formatting through:

```vim
:Format
```

Format-on-save remains disabled by default.

The Markdown pack must not introduce a separate formatting command or formatter-selection system.

### 8.3 Formatter resolution

Formatter selection belongs to the shared language and formatter infrastructure.

The Markdown pack declares its default formatter metadata. Centralized formatter preferences may customize selection according to the existing shared policy.

The implementation must preserve:

- Deterministic formatter selection.
- Existing formatter preference rules.
- Missing-executable diagnostics.
- Explicit formatting behavior.
- The shared `formatters_only` policy.

### 8.4 LSP formatting boundary

Marksman is not the default Markdown formatter.

Do not enable an automatic LSP formatting fallback for Markdown without a separate architectural decision.

### 8.5 Validation

Verify:

- Prettier executable detection.
- Formatter metadata collection.
- Formatter resolution.
- `:Format` on representative Markdown documents.
- Formatting of lists, tables, links, and code blocks.
- Behavior when Prettier is unavailable.
- Preservation of unsaved buffer content until the user explicitly saves.

## 9. Markdown linting

### 9.1 Tool selection

The implementation uses `markdownlint-cli2`.

Repository: https://github.com/DavidAnson/markdownlint-cli2

The central configuration is:

`.markdownlint-cli2.yaml`

The configuration defines the HETFS Markdown quality baseline. Rules are enabled by default, with explicit rule parameters and exceptions.

### 9.2 Neovim integration

The integration is:

`lua/langs/markdown/lint.lua`

The user-facing command is:

```vim
:MarkdownLint
```

The command runs only when explicitly invoked. Linting is not automatically triggered on save.

### 9.3 Execution architecture

The integration:

1. Resolves Node.js and `markdownlint-cli2`.
2. Resolves the CLI's Node.js entry point.
3. Locates the HETFS baseline configuration.
4. Locates the project-level Markdown configuration.
5. Validates the project configuration.
6. Captures the current buffer content.
7. Sends the content through standard input.
8. Receives structured JSON output.
9. Validates the diagnostic contract.
10. Publishes findings through `vim.diagnostic`.

The implementation uses asynchronous process execution. It does not need to save the current buffer before linting.

### 9.4 HETFS baseline and project overrides

The HETFS configuration is always supplied as the baseline.

Project-level configuration may override Markdown rules through the supported configuration format.

The project validator is:

`scripts/markdownlint/validate-config.mjs`

The validator checks the project-level CLI configuration format and requires rule overrides to be contained under `config:`.

The supported project-level configuration file is:

`.markdownlint-cli2.yaml`

The validator recognizes other CLI configuration filenames so it can report unsupported project configuration formats rather than silently ignoring them.

This validation is important because markdownlint-cli2 options and Markdown rule overrides have different configuration responsibilities.

### 9.5 Structured diagnostic formatter

The custom formatter is:

`scripts/markdownlint/formatter.mjs`

It converts markdownlint-cli2 findings into structured JSON.

The output includes information such as:

- File name.
- Line number.
- Column.
- Diagnostic length.
- Severity.
- Rule names.
- Rule description.
- Error detail.
- Error context.

The Neovim integration validates the returned JSON before publishing diagnostics. This protects the diagnostic layer from malformed or unexpected formatter output.

### 9.6 Unsaved-buffer handling

The integration sends the current buffer contents through standard input.

It preserves the current end-of-line state when preparing the content.

The document does not need to be saved before linting.

### 9.7 Project root discovery

Named buffers use project configuration markers to discover the project root.

The implementation recognizes:

- `.markdownlint-cli2.jsonc`
- `.markdownlint-cli2.yaml`
- `.markdownlint-cli2.cjs`
- `.markdownlint-cli2.mjs`

If no matching root is found, it falls back to Neovim's current working directory.

Unnamed buffers do not provide a normal file path for project-root discovery. Their fallback is therefore Neovim's current working directory.

### 9.8 Asynchronous result safety

The integration tracks requests per buffer.

It uses request identity and the buffer's changedtick to reject stale results.

It also handles:

- Invalid or unloaded buffers.
- Superseded requests.
- Process startup failures.
- Nonzero process exit codes.
- Malformed JSON.
- Invalid diagnostic fields.
- Missing dependencies.
- Invalid project configuration.

A lint result must not overwrite diagnostics for a buffer that has changed since the request started.

### 9.9 Exit-code handling

A markdownlint-cli2 exit code of `1` is valid when lint findings are present.

Other nonzero exit codes are treated as execution failures.

The integration must distinguish lint findings from process failures.

### 9.10 Validation

Verify:

- Valid Markdown documents.
- Deliberate lint violations.
- Rule overrides.
- Unsupported project configuration formats.
- Invalid configuration structure.
- Named-buffer project-root discovery.
- Current working directory fallback.
- Unsaved-buffer input.
- Structured JSON output.
- Diagnostic publication.
- Stale-result rejection.
- Malformed JSON.
- Missing Node.js.
- Missing markdownlint-cli2.
- Process startup and exit-code handling.

## 10. Markdown table of contents

### 10.1 Tool selection

The implementation uses `@frat/markdown-toc`.

Package: https://www.npmjs.com/package/@frat/markdown-toc

The verified package version is `1.3.0`.

The global installation command is:

```powershell
npm install --global @frat/markdown-toc
```

The executable is:

```text
markdown-toc
```

### 10.2 Neovim integration

The implementation is:

`lua/langs/markdown/toc.lua`

The user-facing command is:

```vim
:MarkdownToc
```

The corresponding keymap is:

```text
<leader>mo
```

### 10.3 Marker format

The integration uses:

```markdown
<!-- toc -->

<!-- tocstop -->
```

Both markers are required.

The integration validates that:

- Exactly one opening marker exists.
- Exactly one closing marker exists.
- The opening marker precedes the closing marker.

Invalid marker arrangements must produce actionable errors.

### 10.4 Execution architecture

The integration:

1. Resolves Node.js.
2. Resolves the `markdown-toc` executable.
3. Locates the package entry point.
4. Validates the current buffer.
5. Captures the current buffer content.
6. Writes the content to a temporary file.
7. Runs the TOC generator asynchronously.
8. Reads the generated content.
9. Validates the request and buffer state.
10. Updates the buffer only after successful execution.
11. Cleans up the temporary file.

The implementation supports the maintained `@frat/markdown-toc` package and its package entry-point resolution.

### 10.5 Buffer safety

The command must:

- Use current buffer content, including unsaved changes.
- Avoid automatic saving.
- Preserve the original end-of-line setting.
- Avoid updating the buffer after a failed process.
- Reject stale results.
- Avoid updating invalid or non-modifiable buffers.
- Clean up temporary files.
- Avoid unnecessary buffer updates when generated content is unchanged.

Repeated execution should be idempotent when the document structure has not changed.

### 10.6 Validation

Verify:

- Package installation.
- Executable discovery.
- Package entry-point resolution.
- Valid marker handling.
- Missing marker handling.
- Duplicate marker handling.
- Invalid marker ordering.
- Unsaved-buffer input.
- Successful buffer updates.
- Idempotency.
- Stale-result handling.
- Temporary-file cleanup.
- Missing dependency behavior.
- Process failure behavior.
- No automatic saving.

## 11. Mermaid diagram rendering

### 11.1 Baseline diagram format

Mermaid is the baseline diagram format.

Reference: https://mermaid.js.org/

Mermaid provides a text-based diagram syntax suitable for Markdown documents.

The dedicated Neovim integration is separate from the default Markdown renderer's internal Mermaid support.

### 11.2 Dedicated rendering command

The implementation is:

`lua/langs/markdown/mermaid.lua`

The user-facing command is:

```vim
:MermaidRender
```

The command is mapped to:

```text
<leader>mr
```

The mapping is buffer-local and is registered for Markdown buffers.

### 11.3 Dedicated workflow

The command:

1. Identifies the Mermaid fenced code block under the cursor.
2. Extracts the diagram source.
3. Resolves the Mermaid CLI executable.
4. Resolves or uses the configured browser.
5. Supplies Puppeteer browser configuration.
6. Runs Mermaid CLI.
7. Generates an SVG.
8. Opens the generated SVG through Neovim's system-opening interface.

The extraction workflow supports backtick and tilde fenced code blocks.

### 11.4 External dependencies

The dedicated workflow requires:

| Dependency | Responsibility |
|---|---|
| Mermaid CLI (`mmdc`) | Converts Mermaid source into SVG |
| Node.js runtime | Executes the Mermaid CLI |
| Puppeteer | Controls browser-based rendering |
| Chrome or Chromium | Provides the browser used for rendering |

Mermaid CLI: https://github.com/mermaid-js/mermaid-cli

Puppeteer: https://pptr.dev/

Browser configuration must be explicit and valid.

The implementation supports:

- `CHROME_PATH`
- `CHROMIUM_PATH`
- Puppeteer configuration through `--puppeteerConfigFile`

### 11.5 No automatic installation

The dedicated Lua command must not:

- Install Mermaid CLI.
- Install Node.js.
- Install Chrome or Chromium.
- Use an `npx` installation fallback.
- Silently download missing dependencies.

Missing dependencies must produce actionable diagnostics.

### 11.6 Rendering output

The dedicated workflow generates SVG output.

The Markdown source buffer must remain unchanged.

A failed render must not be reported as a successful diagram generation.

The generated output should be opened through the system opener rather than changing the source document.

### 11.7 Relationship with md-render.nvim

There are two separate Mermaid workflows.

| Workflow | Responsibility |
|---|---|
| `md-render.nvim` | Renders Mermaid diagrams as part of its Markdown preview |
| `:MermaidRender` | Extracts and renders the Mermaid block under the cursor as a standalone SVG |

These workflows must not be conflated.

The no-`npx` rule described above applies to the dedicated Lua integration. It must not be incorrectly attributed to the internal implementation of `md-render.nvim`.

The renderer's own optional dependency and Mermaid behavior must be documented according to its upstream implementation and the features actually selected.

### 11.8 Windows validation record

The reported Windows test environment included:

- Mermaid CLI `12.2.0`.
- Neovim `0.12.6`.
- Chrome at:

```text
C:\Program Files\Google\Chrome\Application\chrome.exe
```

The configured browser was reported to work with Mermaid CLI and generate SVG output.

The Mermaid Lua integration was also reported as implemented and tested.

Do not infer macOS or Linux compatibility from the Windows validation record.

### 11.9 Validation

Verify:

- Fenced-block extraction.
- Backtick and tilde fences.
- Cursor-position handling.
- Invalid or missing Mermaid blocks.
- Mermaid CLI discovery.
- Node.js discovery.
- Browser discovery.
- Explicit browser configuration.
- Puppeteer configuration.
- SVG generation.
- System opening.
- Missing dependency diagnostics.
- Invalid diagram diagnostics.
- Process failure handling.
- Request cancellation.
- Timeout behavior.
- Temporary-file cleanup.
- Source-buffer preservation.
- Preservation of previous successful output when a new render fails.

Do not claim that cancellation terminates the entire browser process tree unless that behavior has been independently verified.

## 12. Markdown rendering

### 12.1 Default renderer

The accepted default renderer is:

`delphinus/md-render.nvim`

Repository: https://github.com/delphinus/md-render.nvim

The plugin configuration is:

`lua/plugins/md-render.lua`

The plugin is installed through Neovim's native `vim.pack` workflow.

It provides terminal-native Markdown preview functionality.

Preview activation is explicit. The renderer does not start automatically when Neovim starts or when a Markdown buffer opens.

### 12.2 Renderer responsibilities

The renderer owns the visual preview workflow.

Its responsibilities are separate from:

- Marksman language intelligence.
- Tree-sitter syntax parsing.
- Prettier formatting.
- markdownlint diagnostics.
- TOC generation.
- The dedicated Mermaid command.

The renderer's internal implementation must not be duplicated in the Markdown language pack.

### 12.3 Terminal compatibility

The reported target environment includes:

| Component | Tested environment |
|---|---|
| Operating system | Windows |
| Neovim | `0.12.6` |
| Terminal | WezTerm |
| WezTerm version | `20240203-110809-5046fc22` |
| Renderer | `md-render.nvim` |

Interactive validation was reported as successful in this environment.

This evidence must not be generalized to every terminal emulator or operating system.

### 12.4 Rendering compatibility contract

The default renderer's regression contract includes:

- CommonMark soft-break behavior.
- Paragraph continuation.
- List-item continuation lines.
- Blockquote continuation lines.
- Nested lists and blockquotes.
- CJK paragraph joining without unintended spaces.
- CJK-aware line wrapping.
- Documented Japanese kinsoku behavior.
- Inline formatting.
- Links and images.
- Fenced code blocks.
- Mermaid rendering as inline images where supported by the renderer.

These requirements should be covered by representative fixtures and interactive tests.

The renderer's actual behavior must be distinguished from the behavior of the dedicated Mermaid command.

### 12.5 Optional dependencies

Optional rendering features may require additional external tools or terminal capabilities.

Potential feature-specific dependencies include:

- Terminal graphics support.
- Mermaid CLI and browser-rendering dependencies.
- D2.
- archDraw.
- BudouX.
- FFmpeg and ffprobe.
- ImageMagick.

Do not treat this list as a universal mandatory installation set.

Each dependency must be tied to a specific feature and verified against the renderer's actual requirements.

Basic Markdown editing must not depend on optional rendering tools.

### 12.6 Default renderer mappings

The current mappings are defined in:

`lua/config/keymaps.lua`

| Mapping | Description |
|---|---|
| `<leader>mp` | Toggle the `md-render.nvim` preview |
| `<leader>mt` | Toggle the `md-render.nvim` preview in a tab |
| `<leader
