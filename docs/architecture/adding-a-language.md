# Adding a New Language

This guide defines the standard process for integrating a new programming language into `nvim-config`.

The objective is to make language support predictable, modular, and consistent with the project's native-first architecture.

> **Core principle:** Add only the configuration required by the language. Reuse existing infrastructure before introducing new modules, dependencies, or abstractions.

## 1. Architecture and ownership

Language support is distributed across existing project modules. Each module has a defined responsibility.

| Component | Responsibility |
|---|---|
| `lua/langs/` | Language-specific configuration and metadata |
| `lua/langs/init.lua` | Language-pack discovery, activation, initialization, and metadata aggregation |
| `lua/config/languages.lua` | Explicit language-pack activation and user preferences |
| `lua/config/keymaps.lua` | Central ownership of user-facing keymaps and language workflows |
| `lua/config/autocmds.lua` | Buffer-specific configuration and workflow registration |
| `lua/config/lsp.lua` | Shared native LSP attachment behavior |
| `lua/plugins/lsp.lua` | Installation of `nvim-lspconfig` server definitions |
| `lua/plugins/treesitter.lua` | Tree-sitter parser registration and installation |
| `lua/config/format.lua` | Formatter resolution and formatting policy |
| `lua/plugins/conform.lua` | Conform plugin setup |

### Ownership rules

1. Language-specific configuration belongs in `lua/langs/`.
2. Shared infrastructure belongs in `lua/config/` or `lua/plugins/`, according to its responsibility.
3. User-facing keymaps remain centralized in `lua/config/keymaps.lua`.
4. Language packs must not duplicate shared LSP attachment behavior.
5. Language packs must not install external tools automatically.
6. Existing infrastructure must be reused when it already provides the required functionality.
7. New abstractions require a demonstrated architectural need.

## 2. Understand the language-pack contract

The language registry automatically discovers language-pack files in `lua/langs/`.

A language pack:

- Must use a filename corresponding to its language name.
- Must return a Lua table.
- May declare metadata supported by the registry.
- May implement an optional `setup()` function.
- Must be explicitly enabled through `lua/config/languages.lua` before initialization.

The registry exposes two primary operations:

- `require("langs").setup()` initializes enabled language packs.
- `require("langs").collect(field)` aggregates metadata from enabled language packs.

Metadata keys must have exactly one owning language pack. Duplicate ownership is treated as an error.

Metadata-only packs do not require a `setup()` function.

**Discovery does not imply activation.** A language pack may exist in the repository without being enabled.

## 3. Step 1: Inspect existing implementations

Before creating a language pack, inspect the existing architecture.

1. Review a language pack with similar requirements.
2. Inspect the language registry and its metadata contract.
3. Review formatter configuration and resolution.
4. Inspect Tree-sitter integration.
5. Review LSP configuration and shared attachment behavior.
6. Review language workflow conventions in `config.keymaps`.
7. Inspect relevant autocmd registrations.
8. Check whether existing plugins or native Neovim features already provide the required behavior.

Prefer an existing implementation with similar characteristics.

Examples:

- A language requiring only formatting and Tree-sitter support may need no custom initialization.
- A language requiring an LSP server may need a small `setup()` function.
- A language requiring build and test commands may need buffer-local workflow mappings.

Do not copy an entire language pack without understanding which parts are necessary.

## 4. Step 2: Create the language pack

Create:

```text
lua/langs/<language>.lua
```

A metadata-only language pack can follow this structure:

```lua
-- Language-specific configuration.

return {
  formatters = {
    -- Filetype = { formatter }
  },

  parser_by_filetype = {
    -- Filetype = parser
  },
}
```

Only declare metadata supported by the current registry and consumed by the corresponding integration.

The existing registry supports:

- `formatters`
- `parser_by_filetype`
- `parser_dependencies_by_filetype`

Do not introduce arbitrary metadata fields without first establishing their consumer and ownership contract.

### Optional setup function

When language-specific initialization is required, add a `setup()` function:

```lua
local M = {}

function M.setup()
  -- Language-specific initialization.
end

return M
```

Use this function for language-specific initialization, such as native LSP activation.

Keep it focused. Do not place shared configuration or unrelated workflow implementations inside the function.

## 5. Step 3: Enable the language pack

Edit:

```text
lua/config/languages.lua
```

Add an explicit activation entry:

```lua
packs = {
  -- Existing language packs.
  example = true,
}
```

The registry initializes only explicitly enabled packs.

Use `false` when a pack should remain available in the repository but disabled by default.

Do not modify `lua/langs/init.lua` to register the new language. Automatic discovery is already implemented.

## 6. Step 4: Configure native LSP when needed

First determine whether the language requires an LSP server.

The project uses:

- `nvim-lspconfig` for maintained server definitions.
- Neovim's native LSP API for configuration and activation.
- `lua/config/lsp.lua` for shared attachment behavior.

A language pack can enable a server directly:

```lua
local M = {}

function M.setup()
  vim.lsp.enable("example_server")
end

return M
```

Before enabling a server:

1. Confirm that its definition exists in the installed `nvim-lspconfig` version.
2. Confirm that the server executable is available on `PATH`.
3. Check whether the default server configuration is sufficient.
4. Add custom configuration only when a demonstrated requirement exists.

Use Neovim's native LSP configuration and activation APIs.

Do not use the legacy interface:

```lua
require("lspconfig").example_server.setup({})
```

Do not create a custom file under `lua/lsp/servers/` simply because a language is new.

A custom server configuration is justified only when the language requires behavior that cannot be expressed cleanly through the existing native configuration.

Do not duplicate shared `LspAttach` behavior or LSP keymaps inside language packs.

## 7. Step 5: Configure formatting when needed

Formatter metadata belongs in the language pack:

```lua
return {
  formatters = {
    example = {
      "example_formatter",
    },
  },
}
```

The formatter key must match the relevant Neovim filetype.

The formatter identifier must match the corresponding Conform formatter definition.

The existing formatting architecture provides:

- Language-pack formatter defaults.
- User-defined formatter preferences.
- `preferred` formatter selection.
- `stop_after_first` behavior.
- `formatters_only` configuration.
- Manual formatting through `:Format`.
- Optional format-on-save, disabled by default.

Do not create language-specific formatting logic when the existing Conform integration already supports the formatter.

Do not introduce LSP formatting as an implicit fallback. The project explicitly uses:

```lua
lsp_format = "never"
```

Do not enable format-on-save for a new language without an explicit architectural decision.

## 8. Step 6: Configure Tree-sitter when needed

Declare parser mappings in the language pack:

```lua
return {
  parser_by_filetype = {
    example = "example",
  },
}
```

When a filetype requires additional parsers, use the existing dependency metadata:

```lua
return {
  parser_by_filetype = {
    example = "example",
  },

  parser_dependencies_by_filetype = {
    example = {
      "another_parser",
    },
  },
}
```

The primary parser provides the parser mapping for the filetype. Additional parsers are installed as dependencies without being started on the current buffer.

Before declaring a parser:

1. Confirm the parser name recognized by the project's Tree-sitter integration.
2. Confirm the actual Neovim filetype.
3. Check whether the filetype and parser names differ.
4. Verify that additional parser dependencies are genuinely required.

Do not modify `lua/plugins/treesitter.lua` for ordinary language additions. It already collects metadata from enabled language packs.

## 9. Step 7: Add language workflows only when justified

Some languages require more than LSP, formatting, and syntax highlighting.

Examples include:

- Running a source file.
- Building a project.
- Running tests.
- Running a linter.
- Running a type checker.
- Executing language-specific project commands.

Before implementing a workflow, identify the required commands, their dependencies, and how they should resolve the project root.

Add user-facing mappings to:

```text
lua/config/keymaps.lua
```

Follow the existing language-specific workflow conventions. For example:

```lua
function M.example(bufnr)
  -- Register buffer-local language mappings.
end
```

Register the method through an appropriate `FileType` autocmd in:

```text
lua/config/autocmds.lua
```

### Workflow requirements

Language workflows must:

- Use buffer-local mappings where appropriate.
- Provide meaningful descriptions for every mapping.
- Use argument lists instead of concatenated shell commands.
- Execute commands from the correct project directory.
- Prefer asynchronous execution for potentially long-running processes.
- Capture standard output and standard error.
- Preserve and report process exit status.
- Handle missing executables and process startup failures.
- Avoid blocking Neovim's UI.
- Respect project-specific configuration files.
- Never silently install missing tools.

Do not introduce mappings that duplicate existing native commands or plugin functionality without a clear benefit.

## 10. Step 8: Handle external dependencies

Language packs configure Neovim. They do not manage external tool installation.

External dependencies may include:

- Language runtimes.
- Language servers.
- Formatters.
- Linters.
- Debug adapters.
- Build tools.

For each dependency, document:

1. Its purpose.
2. Whether it is required or optional.
3. Which command or feature depends on it.
4. How users can verify its availability.

Use the project's established dependency-management architecture when available.

Do not introduce Mason, automatic installation, or a new dependency manifest solely to support one language.

A missing external executable should produce a useful diagnostic rather than trigger an automatic installation attempt.

## 11. Step 9: Add buffer-specific configuration only when necessary

Some languages require buffer-specific settings, such as:

- Indentation.
- Folding.
- Text wrapping.
- Comment behavior.
- Language-specific mappings.

Place these settings in the appropriate `FileType` autocmd in:

```text
lua/config/autocmds.lua
```

Keep the configuration focused.

Do not create an autocmd merely to repeat behavior already handled by Neovim or an existing plugin.

## 12. Step 10: Validate the integration

Validation must cover the actual behavior introduced by the language pack.

### Static validation

Verify that:

- Lua syntax checks pass.
- Formatting checks pass.
- Language registry discovery succeeds.
- Pack activation is valid.
- Metadata aggregation succeeds.
- No duplicate metadata ownership exists.

### LSP validation

When LSP is enabled, verify that:

- The server executable is available.
- Neovim recognizes the server configuration.
- The server attaches to the intended filetype.
- Shared LSP mappings work.
- Diagnostics are delivered correctly.

### Formatting validation

When a formatter is configured, verify that:

- The formatter executable is available.
- Conform recognizes the formatter.
- Manual `:Format` works.
- The formatter produces valid output.
- User-defined formatter preferences resolve correctly.

### Tree-sitter validation

When a parser is configured, verify that:

- The parser mapping is correct.
- The parser can be installed.
- Neovim can load it.
- Highlighting starts for the intended filetype.
- Additional parser dependencies are handled correctly.

### Workflow validation

When language workflows are introduced, verify that:

- Commands run from the intended directory.
- Project-root detection works.
- Standard output and standard error are captured.
- Exit codes are preserved.
- Missing executables are handled correctly.
- Failure cases do not block Neovim.

### Smoke tests

Add or update smoke-test coverage according to the project's existing test architecture.

Do not bypass the existing modularization effort or introduce a separate test runner for one language.

A syntax check alone does not prove that an LSP server, formatter, parser, or workflow works correctly.

## 13. Step 11: Document the language integration

Document the language's:

- Supported filetypes.
- Language server.
- Formatter.
- Tree-sitter parser.
- Required external tools.
- Optional external tools.
- Available workflows and keymaps.
- Project-specific configuration requirements.
- Known limitations.

Keep documentation consistent with the actual implementation.

Do not document features that have not been implemented and validated. Clearly identify planned or incomplete functionality.

## 14. Files that normally change

A typical integration should modify only the files required by its capabilities.

| File | When to modify |
|---|---|
| `lua/langs/<language>.lua` | Every new language pack |
| `lua/config/languages.lua` | When the pack should be enabled |
| `lua/config/keymaps.lua` | When adding language workflows |
| `lua/config/autocmds.lua` | When adding buffer-specific behavior |
| `docs/languages/` | When documenting the language integration |
| Tests or smoke suites | When adding or extending test coverage |

The following shared files should normally remain unchanged:

- `init.lua`
- `lua/langs/init.lua`
- `lua/config/lsp.lua`
- `lua/config/format.lua`
- `lua/plugins/lsp.lua`
- `lua/plugins/treesitter.lua`

Modify shared infrastructure only when the new language exposes a genuine limitation in the existing contract.

## 15. Definition of done

A language integration is complete when all applicable requirements are satisfied:

- [ ] The language pack follows the registry contract.
- [ ] The pack is explicitly enabled or intentionally disabled.
- [ ] Required LSP configuration is correct.
- [ ] Formatter metadata is correct, when applicable.
- [ ] Tree-sitter metadata is correct, when applicable.
- [ ] Language workflows follow existing conventions, when applicable.
- [ ] External dependencies are documented.
- [ ] Buffer-specific configuration is justified.
- [ ] Static validation passes.
- [ ] Relevant behavior has been tested.
- [ ] Documentation matches the implementation.
- [ ] No unnecessary shared abstractions or duplicated logic have been introduced.

## 16. Architectural principles to preserve

Every new language integration must respect these principles:

1. **Native first:** Prefer Neovim's built-in capabilities and APIs.
2. **Explicit activation:** A discovered language pack is not automatically enabled.
3. **Modular ownership:** Each component has a clearly defined responsibility.
4. **Minimum installation:** Add only dependencies required by the intended functionality.
5. **No silent installation:** External tools remain outside the language-pack lifecycle.
6. **Deterministic behavior:** Discovery, metadata ownership, and configuration resolution must remain predictable.
7. **Shared infrastructure:** Reuse central LSP, formatting, Tree-sitter, and workflow infrastructure.
8. **Incremental development:** Add one capability at a time and validate it.
9. **Evidence-based configuration:** Introduce custom behavior only when a concrete requirement justifies it.
10. **Documentation and testing:** Treat both as part of the integration, not optional cleanup.

---

**Final rule:** A new language should extend the existing architecture, not create a parallel architecture.


