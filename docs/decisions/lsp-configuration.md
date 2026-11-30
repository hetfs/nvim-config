# ADR: Adopt nvim-lspconfig for Language Server Definitions

- **Status:** Accepted
- **Date:** 2026-10-24

## Context

This project prioritizes Neovim's built-in capabilities and introduces plugins only when their benefits justify the additional dependency.

Neovim provides a native Language Server Protocol (LSP) client and APIs for configuring and enabling language servers. These native APIs remain the project's primary interface for LSP configuration and activation.

The `nvim-lspconfig` project provides maintained configurations for individual language servers, including server commands, supported filetypes, and workspace root detection. Reusing these definitions reduces unnecessary duplication and the maintenance burden as language support expands.

Adopting `nvim-lspconfig` does not require adopting its legacy configuration interface. Its server definitions can be used alongside Neovim's native `vim.lsp.config()` and `vim.lsp.enable()` APIs.

Stage 09 — LSP and `lazydev` establishes the initial language-server workflow. Its scope is deliberately limited to Lua development support, with additional language support introduced in subsequent roadmap stages.

Language-server definitions, project-specific configuration, server activation, and external executable management must remain separate responsibilities.

## Decision

**Accept `nvim-lspconfig` as a Stage 09 dependency for maintained language-server definitions.**

The project will use `nvim-lspconfig` with Neovim's native LSP APIs:

- Use `vim.lsp.config()` to configure language servers and apply project-specific overrides.
- Use `vim.lsp.enable()` to explicitly enable the selected language servers.
- Reuse upstream server definitions rather than unnecessarily duplicating server-specific defaults.
- Do not use the legacy `require("lspconfig")` configuration interface.
- Keep language-server executable installation and management outside the Neovim plugin configuration.
- Introduce additional language servers only in their designated roadmap stages.

LuaLS (`lua-language-server`) is the initial language server for Stage 09. Its executable must be installed independently and available on `PATH`.

`lazydev.nvim` is a separate development helper that improves LuaLS awareness of Neovim APIs and installed Lua libraries. It does not install, configure, or manage the LuaLS executable.

Python language-server integration remains deferred to Stage 13. Accepting `nvim-lspconfig` does not authorize implementing Python support ahead of that stage.

## Alternatives Considered

### 1. Maintain all server definitions directly

Use Neovim's native APIs and maintain every language-server definition within the project.

**Advantages**

- Avoids an additional plugin dependency.
- Keeps server definitions entirely project-owned.
- Makes every maintained server setting explicit.

**Trade-offs**

- Requires maintaining server-specific commands, filetypes, and root detection.
- Duplicates configuration already maintained upstream.
- Increases maintenance as the supported language inventory grows.

**Outcome:** Not selected. Native APIs remain the configuration and activation interface, but upstream definitions are preferred where they provide the required functionality.

### 2. Adopt `nvim-lspconfig` with its legacy interface

Configure servers through `require("lspconfig")` and the plugin's legacy setup interface.

**Advantages**

- Familiar to users of existing Neovim configurations.
- Provides an established server setup pattern.

**Trade-offs**

- Introduces a separate configuration interface despite Neovim's native LSP APIs.
- Does not align with the project's native-first architecture.

**Outcome:** Rejected. The project will not use the legacy `require("lspconfig")` interface.

### 3. Use upstream definitions with native Neovim APIs

Use `nvim-lspconfig` for maintained server definitions while retaining native configuration and activation.

**Advantages**

- Avoids unnecessary duplication of upstream defaults.
- Preserves the native-first LSP architecture.
- Keeps configuration overrides and server activation explicit.
- Provides a consistent foundation for future language packs.

**Trade-offs**

- Adds a third-party dependency.
- Requires compatibility checks against the minimum supported Neovim version.
- Requires understanding how upstream definitions interact with project-specific overrides.

**Outcome:** Selected.

### 4. Introduce language servers incrementally

Add only the language servers required by each roadmap stage rather than enabling broad language support immediately.

**Advantages**

- Keeps each stage focused and independently verifiable.
- Avoids premature language-specific configuration.
- Aligns external dependencies with demonstrated requirements.

**Trade-offs**

- Each additional language server requires its own configuration and validation when introduced.

**Outcome:** Selected. Stage 09 is limited to LuaLS, while Python support remains deferred to Stage 13.

## Evaluation Criteria

The selected approach must satisfy the following criteria:

1. **Functionality:** Support the language servers and capabilities explicitly required by each implementation stage.
2. **Configuration ownership:** Reuse maintained upstream definitions while keeping project-specific overrides explicit.
3. **Compatibility:** Work with the minimum supported Neovim version, currently 0.12.0 or later.
4. **Maintainability:** Avoid duplicating upstream defaults without a documented reason.
5. **Extensibility:** Allow future language packs to provide server-specific configuration without redesigning the shared LSP architecture.
6. **Dependency justification:** Keep the plugin's responsibility narrow and document why it is required.
7. **Separation of concerns:** Keep upstream definitions, native LSP configuration and activation, language-specific settings, and executable management distinct.
8. **Operational validation:** Verify configuration loading, server startup, buffer attachment, diagnostics, and required LSP capabilities in a real Neovim session.

## Relationship to lazydev

`lazydev.nvim` is selected independently as a supporting dependency for the Lua development workflow.

Its responsibility is to improve LuaLS awareness of Neovim APIs and installed Lua libraries. It does not replace LuaLS, install its executable, or determine how language servers are configured and enabled.

The decision to use `lazydev.nvim` is independent of the decision to adopt `nvim-lspconfig`. Each dependency has a distinct responsibility:

- **`nvim-lspconfig`:** Supplies maintained language-server definitions.
- **Neovim native LSP APIs:** Configure and enable selected servers.
- **`lazydev.nvim`:** Improves the Lua development environment.
- **External dependency provisioning:** Installs and manages language-server executables.

## Consequences

The accepted decision establishes the following architectural boundaries:

- `nvim-lspconfig` is an approved dependency for maintained language-server definitions.
- Neovim's native `vim.lsp.config()` and `vim.lsp.enable()` APIs remain the configuration and activation interface.
- The legacy `require("lspconfig")` interface is not used.
- LuaLS is the initial Stage 09 server and must be installed externally.
- `lazydev.nvim` provides Lua development enhancements but does not manage the LuaLS executable.
- Python language-server support remains deferred to Stage 13.
- Mason is not part of the default configuration or external dependency-management strategy.
- Language-specific server settings belong to the corresponding language pack.
- Shared LSP attachment behavior and keymaps remain configuration-owned.
- Server activation remains explicit. Adopting `nvim-lspconfig` does not enable every server definition it provides.
- The plugin inventory, architecture documentation, roadmap, and external-tools documentation must reflect these boundaries.

## Validation

Stage 09 must satisfy the following checks before it can be considered complete:

- Confirm that the configuration loads without errors on the minimum supported Neovim version.
- Verify that the LuaLS definition is available through Neovim's native LSP configuration API.
- Confirm that `lua-language-server` is installed and starts successfully in the intended environment.
- Verify that LuaLS attaches to an appropriate Lua buffer and workspace.
- Test diagnostics, hover, and the configured buffer-local navigation mappings.
- Confirm that missing executables or unavailable servers produce clear, actionable errors.
- Run applicable syntax checks, smoke tests, formatting checks, and `git diff --check`.
- Record any limitations discovered during live testing.

Successful Lua syntax validation alone does not establish that the LSP workflow operates correctly. A configured server is not considered operational until its startup, buffer attachment, and required capabilities have been verified.

## Follow-up

Implement and validate the Stage 09 workflow using the accepted architecture.

Update the plugin inventory, architecture documentation, roadmap, and external-tools documentation to reflect this decision. Keep Python language-server support deferred to Stage 13.

Revisit this ADR only if upstream server definitions, Neovim's supported LSP APIs, or project requirements change sufficiently to justify reconsidering the dependency.
