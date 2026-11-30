# Web Language Support Architecture

## 1. Purpose

This document describes the architecture, organization, shared tooling, and implementation status of web-language support in the Neovim configuration.

The design follows the project's broader language-support principles:

- Language-specific configuration belongs in independent language packs.
- Shared infrastructure is centralized.
- Language packs declare their language-specific requirements and metadata.
- External tools are installed independently of Neovim startup.
- Native Neovim APIs are preferred.
- Plugins and external tools are introduced only when they provide necessary functionality.
- Optional integrations remain independent of unrelated language packs.

The objective is to provide web-development support without introducing a monolithic configuration module or unnecessary dependencies between technologies.

## 2. Architectural Principles

### 2.1 Independent language packs

Each supported language or technology should have a clearly defined language pack.

Where the registry and activation model permit independent activation, one pack should not require another merely because they share a language server, formatter, parser, or development tool.

For example:

- HTML and CSS have separate language-specific configurations.
- JavaScript and TypeScript have separate language-specific configurations.
- JavaScript and TypeScript can share vtsls without duplicating its server configuration.

Shared tooling must not create unnecessary dependencies between language packs.

### 2.2 Centralized shared infrastructure

Common functionality belongs in shared modules rather than being duplicated across language packs.

Relevant infrastructure includes:

- Native Language Server Protocol configuration and activation.
- Formatter integration through Conform.
- Tree-sitter parser installation and initialization.
- Shared diagnostics and completion infrastructure.
- External-tool availability checks.

Language packs provide technology-specific configuration and metadata. Shared infrastructure implements common behavior.

### 2.3 No monolithic web pack

Do not introduce a central `web.lua` module that combines HTML, CSS, JavaScript, TypeScript, and unrelated web technologies.

Each technology should retain its own language-pack entry point and responsibilities.

Shared integrations should be implemented separately when multiple packs use the same underlying tool.

### 2.4 Optional tooling remains optional

Productivity integrations must not become mandatory dependencies of unrelated language packs.

For example, Emmet is an independently configurable integration. Enabling HTML or CSS support must not automatically install or activate Emmet.

## 3. Directory Architecture

The web-language implementation follows the project's root-level language-pack convention.

The following is a logical illustration of relevant modules, not a complete inventory of implemented files:

```text
lua/
├── langs/
│   ├── init.lua
│   ├── html.lua
│   ├── css.lua
│   ├── javascript.lua
│   └── typescript.lua
│
├── lsp/
│   └── servers/
│       ├── vtsls.lua
│       └── emmet.lua
│
├── config/
│   └── format.lua
│
└── plugins/
    ├── lsp.lua
    └── treesitter.lua
```

Future technologies may introduce additional root-level language packs, such as Vue, Svelte, Astro, XML, and SVG.

These are extension possibilities, not claims that corresponding modules already exist.

### 3.1 Component ownership

| Component | Responsibility |
|---|---|
| `lua/langs/*.lua` | Language-specific configuration and metadata |
| `lua/langs/init.lua` | Language-pack discovery and initialization |
| `lua/lsp/servers/` | Shared language-server integrations |
| `lua/config/format.lua` | Shared formatter configuration |
| `lua/plugins/lsp.lua` | LSP-related plugin configuration |
| `lua/plugins/treesitter.lua` | Shared parser installation and highlighting |

A shared integration should own common server configuration. Individual language packs should not duplicate that configuration.

The registry's actual discovery and activation behavior is defined by its implementation. Directory examples must not be interpreted as evidence of optional subdirectory discovery or user-controlled activation features.

## 4. Core Web Language Packs

### 4.1 HTML

**Language pack:** `lua/langs/html.lua`

The HTML pack owns:

- HTML-specific language configuration.
- HTML formatter metadata.
- HTML Tree-sitter parser metadata.
- HTML-specific settings and requirements.

Shared infrastructure handles LSP activation, formatting, and parser installation.

Current implementation decisions:

| Capability | Implementation |
|---|---|
| Language server | `vscode-html-language-server` |
| LSP configuration | Native `vim.lsp.config()` |
| LSP activation | Native `vim.lsp.enable()` |
| Formatter | Prettier |
| Formatter integration | Conform |
| Tree-sitter parser | `html` |

HTML formatting uses Prettier through Conform. Formatting is manually triggered with `:Format` or the configured formatting keymap.

### 4.2 CSS

**Language pack:** `lua/langs/css.lua`

The CSS pack owns:

- CSS-specific language configuration.
- CSS formatter metadata.
- CSS Tree-sitter parser metadata.
- CSS-related validation settings.

Current implementation decisions:

| Capability | Implementation |
|---|---|
| Language server | `vscode-css-language-server` |
| LSP configuration | Native `vim.lsp.config()` |
| LSP activation | Native `vim.lsp.enable()` |
| Formatter | Prettier |
| Formatter integration | Conform |
| Tree-sitter parser | `css` |

The CSS language server supports CSS, SCSS, and Less filetypes.

These filetypes are handled by the CSS language-server integration. Separate language packs are not necessary solely because the server supports additional stylesheet syntaxes.

### 4.3 JavaScript

**Language pack:** `lua/langs/javascript.lua`

The JavaScript pack owns:

- JavaScript-specific language configuration.
- JavaScript formatter metadata.
- JavaScript Tree-sitter parser metadata.

Current implementation decisions:

| Capability | Implementation |
|---|---|
| Language server | Shared vtsls integration |
| Formatter | Prettier |
| Formatter integration | Conform |
| Tree-sitter parser | `javascript` |

Supported filetypes:

- JavaScript (`.js`)
- JavaScript React/JSX (`.jsx`)

The shared vtsls integration provides language-server configuration and activation.

### 4.4 TypeScript

**Language pack:** `lua/langs/typescript.lua`

The TypeScript pack owns:

- TypeScript-specific language configuration.
- TypeScript formatter metadata.
- TypeScript and TSX Tree-sitter parser metadata.

Current implementation decisions:

| Capability | Implementation |
|---|---|
| Language server | Shared vtsls integration |
| Formatter | Prettier |
| Formatter integration | Conform |
| TypeScript parser | `typescript` |
| TSX parser | `tsx` |

Supported filetypes:

- TypeScript (`.ts`)
- TypeScript React/TSX (`.tsx`)

JavaScript and TypeScript share the vtsls integration, but their language-specific configuration remains separate.

## 5. Shared Language Server Architecture

### 5.1 vtsls integration

JavaScript and TypeScript use the same language server: vtsls.

Its shared integration is located at:

```text
lua/lsp/servers/vtsls.lua
```

The shared module owns:

- vtsls server configuration.
- Filetype aggregation.
- Server activation.
- Coordination between JavaScript and TypeScript configuration.
- Prevention of duplicate server definitions.

The language packs use the shared integration rather than maintaining separate copies of the vtsls configuration.

Conceptually, a language pack delegates shared setup to the integration:

```lua
function M.setup()
  require("lsp.servers.vtsls").setup()
end
```

The actual integration must determine the filetypes it registers using the project's implemented configuration and activation mechanisms.

### 5.2 Filetype activation contract

The intended behavior is to register only the filetypes required by the supported JavaScript and TypeScript configurations.

| JavaScript | TypeScript | Expected vtsls filetypes |
|---|---|---|
| Enabled | Disabled | JavaScript and JSX |
| Disabled | Enabled | TypeScript and TSX |
| Enabled | Enabled | JavaScript, JSX, TypeScript, and TSX |
| Disabled | Disabled | No vtsls activation |

This table describes the intended activation contract. It should be treated as an implementation guarantee only where the actual registry and shared integration enforce these states.

### 5.3 Server ownership

Do not maintain duplicate vtsls server definitions in the JavaScript and TypeScript packs.

The shared integration owns server configuration. Individual packs own their language-specific formatter, parser, and configuration metadata.

This separation avoids duplicated configuration and inconsistent server behavior.

## 6. Formatting Architecture

### 6.1 Prettier

Prettier is the shared formatter for the implemented web-language packs.

It is integrated through Conform.

| Language | Filetype | Formatter |
|---|---|---|
| HTML | `html` | Prettier |
| CSS | `css` | Prettier |
| JavaScript | `javascript` | Prettier |
| TypeScript | `typescript` | Prettier |
| TypeScript React | `typescriptreact` | Prettier |

Formatter requirements are declared by the relevant language packs. Conform provides the shared formatter-selection and execution mechanism.

### 6.2 Formatting policy

The project uses manual formatting.

Supported command:

```vim
:Format
```

The configured formatting keymap is also available.

Current policy:

- Format-on-save is disabled by default.
- LSP formatting fallback is disabled.
- Conform owns formatter selection and execution.
- Language servers provide language intelligence rather than replacing the configured formatter.
- External formatters are installed independently of Neovim startup.

### 6.3 Formatting and linting are separate

Formatting and linting have different responsibilities.

Do not classify ESLint or Stylelint as formatters.

| Tool | Responsibility |
|---|---|
| Prettier | Formatting |
| ESLint | JavaScript and TypeScript linting |
| Stylelint | CSS and related stylesheet linting |

ESLint and Stylelint are separate tooling considerations. Their mention does not imply that either is currently installed, configured, or activated by the web-language packs.

## 7. Tree-sitter Architecture

Shared Tree-sitter configuration is centralized in:

```text
lua/plugins/treesitter.lua
```

Language packs declare parser metadata for their supported filetypes.

Examples:

```lua
parser_by_filetype = {
  html = "html",
}
```

```lua
parser_by_filetype = {
  css = "css",
}
```

```lua
parser_by_filetype = {
  javascript = "javascript",
}
```

```lua
parser_by_filetype = {
  typescript = "typescript",
  typescriptreact = "tsx",
}
```

The shared Tree-sitter module is responsible for:

1. Collecting parser metadata from language packs.
2. Resolving the parser associated with a buffer's filetype.
3. Installing missing parsers when required.
4. Initializing Tree-sitter highlighting when the parser is available.

Language packs must not implement independent parser-installation workflows.

## 8. Additional Web Technologies

The architecture can be extended to support additional web technologies without combining them into a single web pack.

Potential extensions include:

| Technology | Proposed pack | Scope |
|---|---|---|
| Vue | `vue.lua` | Vue single-file components |
| Svelte | `svelte.lua` | Svelte components |
| Astro | `astro.lua` | Astro components |
| XML | `xml.lua` | XML documents |
| SVG | `svg.lua` | SVG documents |

These are planned extension points, not implemented language packs.

Each future pack should define:

- Supported filetypes.
- Language-server requirements.
- Formatter requirements.
- Tree-sitter parser metadata.
- Language-specific configuration.
- External executable requirements.

Existing shared tools may be reused when their capabilities and filetype support are appropriate.

A new pack should be introduced only when its configuration and requirements justify independent language-pack ownership.

## 9. Emmet Integration

Emmet is an optional productivity integration for markup and stylesheet authoring.

It remains independent of the HTML and CSS language packs.

### 9.1 Design requirements

The integration follows these rules:

- Emmet is not a required HTML dependency.
- Emmet is not a required CSS dependency.
- Enabling HTML or CSS does not automatically install Emmet.
- Emmet activation is controlled independently.
- Shared LSP infrastructure is reused where appropriate.

Emmet provides abbreviation expansion and authoring assistance. It does not replace HTML or CSS language servers, formatters, or Tree-sitter parsers.

### 9.2 Implementation

Emmet is implemented as an optional shared LSP integration.

| Concern | Implementation |
|---|---|
| npm package | `@olrtg/emmet-language-server` |
| Executable | `emmet-language-server` |
| Installation | Global npm installation, outside Neovim startup |
| LSP configuration name | `emmet_ls` |
| Configuration module | `lua/lsp/servers/emmet.lua` |
| LSP configuration API | Native `vim.lsp.config()` |
| LSP activation API | Native `vim.lsp.enable()` |
| Transport | `--stdio` |
| Root marker | `.git` |
| Completion trigger | Native omnifunc completion with `<C-x><C-o>` |

The `emmet_ls` configuration name reuses the server definition supplied by `nvim-lspconfig`.

That upstream definition targets a different executable, `aca/emmet-ls`. The local configuration explicitly overrides the command with:

```lua
{ "emmet-language-server", "--stdio" }
```

The upstream definition is not modified.

### 9.3 Activation and initialization

Emmet activation is controlled independently through:

```lua
config.languages.tools.emmet
```

The integration requires the setting to be explicitly `true` and verifies that the executable is available before configuring and enabling the server.

Emmet is initialized directly from the root `init.lua`, after:

```lua
require("config.lsp")
```

and before:

```lua
require("langs").setup()
```

This initialization order keeps Emmet independent of language-pack setup.

The integration does not require the HTML or CSS pack to install or activate it.

### 9.4 Supported filetypes

The configured filetypes are:

- HTML (`html`)
- CSS (`css`)
- SCSS (`scss`)
- JavaScript React/JSX (`javascriptreact`)
- TypeScript React/TSX (`typescriptreact`)

Emmet can attach alongside the HTML or CSS language server in the same buffer.

### 9.5 Completion behavior

The integration uses LSP completion items and snippet support.

Completion is manually triggered through:

```text
<C-x><C-o>
```

Automatic abbreviation expansion is not enabled.

This keeps completion behavior explicit and avoids introducing automatic expansion into unrelated editing workflows.

## 10. Language and Tool Configuration

Language-pack configuration and optional shared-tool settings are represented by the project's language configuration.

The documented configuration shape is:

```lua
return {
  packs = {
    html = true,
    css = true,
    javascript = true,
    typescript = true,
  },

  tools = {
    emmet = true,
  },

  formatters = {
    preferred = {},
    stop_after_first = {},
    formatters_only = {},
  },

  format_on_save = {
    enabled = false,
    timeout_ms = 500,
  },
}
```

The configuration distinguishes two responsibilities:

- `packs` represents language-pack settings.
- `tools` represents independently configurable shared integrations, such as Emmet.

The actual activation behavior is determined by the configuration consumers and language registry.

Disabling a language pack does not uninstall its external tools, parsers, or plugins.

Activation controls Neovim configuration; it does not install external software.

## 11. External Tool Management

External tools are installed separately from Neovim startup.

Language configuration must not silently install:

- Language servers.
- Formatters.
- Linters.
- Framework-specific tooling.
- External parser dependencies.

Installation and validation belong to the project's external-tool management workflow.

This separation ensures that Neovim startup remains focused on configuration and activation rather than software provisioning.

The governing principle is:

**Approval is not installation.**

Tool availability should be checked explicitly before dependent functionality is enabled.

## 12. Validation Strategy

Each language pack and optional integration must be validated independently before being declared complete.

Implementation, configuration registration, executable availability, client attachment, and successful feature behavior are distinct validation levels.

### 12.1 Registry validation

Verify:

- Language-pack discovery.
- Expected initialization behavior.
- Parser metadata collection.
- Formatter metadata collection.
- Duplicate metadata detection.

### 12.2 Filetype validation

Verify that representative files receive the expected Neovim filetypes.

Include relevant extensions and framework-specific filetypes where applicable.

### 12.3 Tree-sitter validation

Verify:

- Parser availability.
- Parser installation where necessary.
- Successful parser initialization.
- Syntax highlighting.

### 12.4 LSP validation

For each configured language server, verify:

- Executable availability.
- Server configuration registration.
- Server activation.
- Client initialization.
- Correct buffer attachment.
- Diagnostics.
- Expected language-specific capabilities.

Use Neovim's native LSP client inspection:

```lua
vim.print(vim.lsp.get_clients({ bufnr = 0 }))
```

### 12.5 Formatting validation

Verify:

- Formatter executable availability.
- Correct formatter selection.
- Successful manual formatting.
- Expected formatted output.

Configuration registration alone is not sufficient evidence that formatting works.

### 12.6 Project dependency validation

Framework-specific validation must use an appropriate project environment.

For example, TSX validation may require the relevant JSX type declarations when testing React components.

A missing project dependency must not automatically be treated as a broken Neovim language pack.

### 12.7 Emmet validation

Validate the optional integration independently of language-pack activation.

The validation record includes:

- Global npm package installation.
- Executable discovery through `vim.fn.executable()`.
- Native LSP configuration registration.
- Correct `emmet-language-server --stdio` command override.
- Explicit `tools.emmet` activation.
- Initialization from the root `init.lua`.
- Emmet client initialization and buffer attachment.
- Coexistence with the HTML language server.
- Manual completion through `<C-x><C-o>`.

Do not declare Emmet complete based only on configuration registration or client attachment. Actual abbreviation completion must be exercised in every configured filetype.

The recorded completion tests are:

| Filetype | Validation abbreviation | Result |
|---|---|---|
| HTML | `ul>li.item$*3` | Passed |
| CSS | `m10` | Passed |
| SCSS | `m10` | Passed |
| JSX | `ul>li.item$*3` | Passed |
| TSX | `ul>li.item$*3` | Passed |

## 13. Implementation Status

The following table reflects the documented project validation record.

| Technology | Status |
|---|---|
| HTML | Implemented and validated |
| CSS | Implemented and validated |
| JavaScript | Implemented and validated |
| TypeScript | Implemented and validated |
| Vue | Planned |
| Svelte | Planned |
| Astro | Planned |
| XML | Planned |
| SVG | Planned |
| Emmet | Optional; implemented and validated for HTML, CSS, SCSS, JSX, and TSX |

The shared vtsls integration has been validated with JavaScript and TypeScript enabled together.

The optional Emmet integration has been validated through manual completion in all five configured filetypes.

These statuses describe the recorded implementation and validation results. They do not imply that every possible project configuration, operating system, or framework dependency has been tested.

## 14. Architectural Constraints

The following rules govern future web-language development:

1. Do not introduce a monolithic `web.lua`.
2. Keep HTML, CSS, JavaScript, and TypeScript configuration separate.
3. Avoid unnecessary dependencies between language packs.
4. Keep shared LSP configuration outside individual language packs.
5. Keep formatter infrastructure centralized.
6. Keep Tree-sitter installation and initialization centralized.
7. Do not classify linters as formatters.
8. Keep Emmet optional and independently configurable through `tools.emmet`.
9. Do not install external tools during Neovim startup.
10. Do not duplicate shared language-server configuration.
11. Keep optional shared integrations independent of language-pack activation.
12. Validate actual functionality before declaring an integration complete.
13. Distinguish implemented features from planned extensions.
14. Document intended activation behavior separately from behavior verified in the implementation.

## 15. Summary

The web-language architecture separates language-specific configuration from shared development infrastructure.

HTML, CSS, JavaScript, and TypeScript have independent language-pack responsibilities. Shared services such as vtsls, Conform, and Tree-sitter provide common functionality without requiring duplicated configuration.

Emmet is an implemented optional integration. It uses native Neovim LSP configuration and activation, is controlled independently through `config.languages.tools.emmet`, and is initialized separately from language-pack setup. Manual completion has been validated in HTML, CSS, SCSS, JSX, and TSX.

Additional technologies can be introduced through independent language packs without restructuring the existing architecture.

The guiding principle is:

**Independent language packs. Shared infrastructure. Minimal dependencies. Explicit activation.**
