ADR: Adopt nvim-lspconfig for Language Server Definitions

- Status: Accepted
- Date: 2026-10-24
- Last reviewed: 2026-12-20

Context

This project prioritizes Neovim's built-in capabilities and introduces plugins only when their benefits justify the additional dependency.

Neovim provides a native Language Server Protocol (LSP) client and APIs for configuring and enabling language servers. These native APIs remain the project's primary interface for LSP configuration and activation.

The "nvim-lspconfig" project provides maintained configurations for individual language servers, including server commands, supported filetypes, and workspace root detection. Reusing these definitions reduces unnecessary duplication and the maintenance burden as language support expands.

Adopting "nvim-lspconfig" does not require adopting its legacy configuration interface. Its server definitions can be used alongside Neovim's native "vim.lsp.config()" and "vim.lsp.enable()" APIs.

Stage 09 — LSP and "lazydev" establishes the initial language-server workflow. Its scope is deliberately limited to Lua development support, with additional language support introduced in subsequent roadmap stages.

Language-server definitions, project-specific configuration, server activation, and external executable management must remain separate responsibilities.

JVM Language Intelligence

Java and Kotlin introduce additional requirements beyond conventional language-server definitions.

Their development workflows frequently depend on project-wide indexing, build-system integration, dependency resolution, semantic analysis, refactoring, and test execution.

JetBrains provides "intellij-lsp.nvim", an official Neovim integration that exposes IntelliJ-based Java and Kotlin language intelligence through Neovim's LSP client.

Unlike conventional "nvim-lspconfig" server definitions, this integration manages its own language-server lifecycle and implements additional IntelliJ-specific protocol extensions.

Its advertised capabilities include:

- Java and Kotlin language intelligence.
- Maven, Gradle, Bazel, and JPS project integration.
- Project indexing and semantic analysis.
- Code completion, diagnostics, and navigation.
- References, hierarchies, and refactoring.
- Inlay hints, code actions, and formatting.
- Application execution and debugging.
- Test execution and framework integration.

The integration uses Neovim's native LSP client APIs. It does not require replacing the project's native LSP architecture or adopting the legacy "nvim-lspconfig" interface.

However, it introduces additional operational requirements:

- A separately provisioned IntelliJ language-server executable.
- Significant memory availability during project indexing.
- External build tools and appropriate JDK installations.
- JetBrains licensing requirements for continued language-server use.
- Additional validation because the plugin is still in pre-alpha development.

The plugin and its language server have separate distribution and licensing arrangements. The plugin is distributed under the Apache License 2.0, while continued language-server use requires an eligible JetBrains license after the trial period.

These constraints make unconditional inclusion in the base configuration inappropriate.

Decision

Accept "nvim-lspconfig" as a Stage 09 dependency for maintained language-server definitions.

The project will use "nvim-lspconfig" with Neovim's native LSP APIs:

- Use "vim.lsp.config()" to configure language servers and apply project-specific overrides.
- Use "vim.lsp.enable()" to explicitly enable the selected language servers.
- Reuse upstream server definitions rather than unnecessarily duplicating server-specific defaults.
- Do not use the legacy "require("lspconfig")" configuration interface.
- Keep language-server executable installation and management outside the Neovim plugin configuration.
- Introduce additional language servers only in their designated roadmap stages.

LuaLS ("lua-language-server") is the initial language server for Stage 09. Its executable must be installed independently and available on "PATH".

"lazydev.nvim" is a separate development helper that improves LuaLS awareness of Neovim APIs and installed Lua libraries. It does not install, configure, or manage the LuaLS executable.

Python language-server integration remains deferred to Stage 13. Accepting "nvim-lspconfig" does not authorize implementing Python support ahead of that stage.

Additional Decision: JetBrains IntelliJ LSP for JVM Languages

Accept "intellij-lsp.nvim" as an optional JVM integration candidate, subject to a dedicated evaluation milestone and production acceptance criteria.

The project may integrate the official JetBrains Neovim plugin to provide Java and Kotlin language intelligence.

The following boundaries apply:

- Use "vim.pack" for plugin acquisition, consistent with the project's existing plugin-management architecture.
- Use the plugin's supported setup and native LSP integration rather than introducing another general-purpose LSP framework.
- Keep Java and Kotlin integration optional. The base Neovim configuration must not require the IntelliJ language server.
- Keep external language-server provisioning, updates, and executable management outside Neovim startup.
- Disable automatic language-server downloads through the plugin's configuration.
- Require an explicitly provisioned and validated server executable before activating the integration.
- Preserve the existing native LSP architecture for all other supported languages.
- Do not run competing Java or Kotlin language servers against the same buffers when the IntelliJ integration is active.
- Keep JVM-specific settings within the corresponding language capability rather than introducing JVM-specific behavior into shared LSP configuration.
- Preserve existing completion, diagnostics, navigation, keymap, formatting, and theme conventions.
- Do not make nvim-dap, test execution, or application execution mandatory dependencies of the initial integration.

The IntelliJ integration will not replace "nvim-lspconfig". The two dependencies have distinct responsibilities:

- "nvim-lspconfig" supplies maintained definitions for conventional language servers.
- "intellij-lsp.nvim" provides a specialized integration for IntelliJ-based JVM language intelligence.

The IntelliJ language server must be provisioned independently. Its installation must not occur as a side effect of loading Neovim configuration or starting an unrelated project.

The plugin's pre-alpha maturity and the language server's licensing requirements must be documented before adoption.

Production adoption requires successful completion of the JVM evaluation milestone.

Alternatives Considered

1. Maintain all server definitions directly

Use Neovim's native APIs and maintain every language-server definition within the project.

Advantages

- Avoids an additional plugin dependency.
- Keeps server definitions entirely project-owned.
- Makes every maintained server setting explicit.

Trade-offs

- Requires maintaining server-specific commands, filetypes, and root detection.
- Duplicates configuration already maintained upstream.
- Increases maintenance as the supported language inventory grows.

Outcome: Not selected. Native APIs remain the configuration and activation interface, but upstream definitions are preferred where they provide the required functionality.

2. Adopt "nvim-lspconfig" with its legacy interface

Configure servers through "require("lspconfig")" and the plugin's legacy setup interface.

Advantages

- Familiar to users of existing Neovim configurations.
- Provides an established server setup pattern.

Trade-offs

- Introduces a separate configuration interface despite Neovim's native LSP APIs.
- Does not align with the project's native-first architecture.

Outcome: Rejected. The project will not use the legacy "require("lspconfig")" interface.

3. Use upstream definitions with native Neovim APIs

Use "nvim-lspconfig" for maintained server definitions while retaining native configuration and activation.

Advantages

- Avoids unnecessary duplication of upstream defaults.
- Preserves the native-first LSP architecture.
- Keeps configuration overrides and server activation explicit.
- Provides a consistent foundation for future language packs.

Trade-offs

- Adds a third-party dependency.
- Requires compatibility checks against the minimum supported Neovim version.
- Requires understanding how upstream definitions interact with project-specific overrides.

Outcome: Selected.

4. Introduce language servers incrementally

Add only the language servers required by each roadmap stage rather than enabling broad language support immediately.

Advantages

- Keeps each stage focused and independently verifiable.
- Avoids premature language-specific configuration.
- Aligns external dependencies with demonstrated requirements.

Trade-offs

- Each additional language server requires its own configuration and validation when introduced.

Outcome: Selected. Stage 09 is limited to LuaLS, while Python support remains deferred to Stage 13.

5. Use a conventional Java language server

Use a conventional Java language server, such as Eclipse JDT Language Server, through "nvim-lspconfig".

Advantages

- Integrates with the existing language-server definition architecture.
- Has an established Neovim ecosystem.
- Avoids introducing a specialized IntelliJ integration.

Trade-offs

- Requires separate evaluation of Kotlin support and mixed-language project workflows.
- Does not provide the same IntelliJ-based project intelligence and integration model.
- May require additional tooling and configuration for equivalent JVM development workflows.

Outcome: Not selected as the primary JVM integration at this stage. Conventional Java and Kotlin language servers remain valid alternatives if the JetBrains integration fails its evaluation criteria or licensing requirements become unsuitable.

6. Adopt JetBrains IntelliJ LSP as a mandatory dependency

Include "intellij-lsp.nvim" and its language server in every installation.

Advantages

- Provides a consistent Java and Kotlin development experience.
- Simplifies the availability of JVM language intelligence.

Trade-offs

- Introduces substantial external resource requirements.
- Requires a separately licensed language-server distribution.
- Adds a pre-alpha dependency to every installation.
- Forces unrelated users to carry unnecessary JVM infrastructure.
- Conflicts with the project's optional capability and minimum-installation principles.

Outcome: Rejected. The integration must remain optional.

7. Provision the IntelliJ language server independently

Install and manage the IntelliJ language server outside Neovim, then provide its executable path to the plugin.

Advantages

- Separates editor configuration from external tool management.
- Prevents unexpected downloads during Neovim startup.
- Allows independent version tracking and verification.
- Supports reproducible installation through external provisioning tools.
- Aligns with the project's native-first and declarative tooling principles.

Trade-offs

- Requires an additional provisioning and validation workflow.
- Requires users to manage language-server updates separately.
- Requires clear documentation of licensing and platform requirements.

Outcome: Selected for the JVM integration.

Evaluation Criteria

The selected approach must satisfy the following criteria:

1. Functionality: Support the language servers and capabilities explicitly required by each implementation stage.
2. Configuration ownership: Reuse maintained upstream definitions while keeping project-specific overrides explicit.
3. Compatibility: Work with the minimum supported Neovim version, currently 0.12.0 or later.
4. Maintainability: Avoid duplicating upstream defaults without a documented reason.
5. Extensibility: Allow future language packs to provide server-specific configuration without redesigning the shared LSP architecture.
6. Dependency justification: Keep each plugin's responsibility narrow and document why it is required.
7. Separation of concerns: Keep upstream definitions, native LSP configuration and activation, language-specific settings, and executable management distinct.
8. Operational validation: Verify configuration loading, server startup, buffer attachment, diagnostics, and required LSP capabilities in a real Neovim session.
9. Resource efficiency: Avoid starting unnecessary language servers and measure resource consumption for integrations with substantial indexing requirements.
10. Dependency isolation: Ensure optional language integrations do not become mandatory dependencies of the base configuration.

Additional JVM Evaluation Criteria

The JetBrains integration must additionally satisfy:

1. Native LSP compatibility: Use Neovim's native LSP client without replacing shared LSP configuration or attachment conventions.
2. Client isolation: Prevent competing Java and Kotlin language-server clients from attaching to the same buffers.
3. Project detection: Correctly identify Maven, Gradle, and Bazel project roots, including multi-module workspaces.
4. External provisioning: Support a separately provisioned language server without automatic installation during editor startup.
5. Licensing: Document the language-server licensing model, trial limitations, and user responsibilities.
6. Resource consumption: Measure startup overhead, memory consumption, indexing performance, and shutdown behavior.
7. Platform compatibility: Validate supported Linux, Windows, and macOS environments.
8. Feature integrity: Verify completion, diagnostics, navigation, code actions, refactoring, and inlay hints.
9. Failure handling: Provide actionable errors for missing executables, failed imports, unavailable build tools, and server startup failures.
10. Optionality: Ensure users who do not develop Java or Kotlin can use the base configuration without the IntelliJ language server.

Relationship to lazydev

"lazydev.nvim" is selected independently as a supporting dependency for the Lua development workflow.

Its responsibility is to improve LuaLS awareness of Neovim APIs and installed Lua libraries. It does not replace LuaLS, install its executable, or determine how language servers are configured and enabled.

The decision to use "lazydev.nvim" is independent of the decision to adopt "nvim-lspconfig". Each dependency has a distinct responsibility:

- "nvim-lspconfig": Supplies maintained language-server definitions.
- Neovim native LSP APIs: Configure and enable selected servers.
- "lazydev.nvim": Improves the Lua development environment.
- External dependency provisioning: Installs and manages language-server executables.

Relationship to JetBrains IntelliJ LSP

"intellij-lsp.nvim" provides a specialized Java and Kotlin integration using IntelliJ language intelligence.

It is not a replacement for "nvim-lspconfig" and does not establish a separate shared LSP architecture.

Its responsibilities are limited to:

- Managing the IntelliJ language-server integration.
- Connecting Java and Kotlin buffers to the IntelliJ language server.
- Translating IntelliJ-specific protocol extensions into Neovim functionality.
- Providing JVM-specific project integration and language intelligence.

The following responsibilities remain outside the plugin:

- Plugin acquisition: Managed through "vim.pack".
- Language-server provisioning: Managed independently through external tooling.
- Language-server licensing: Managed according to JetBrains licensing requirements.
- Shared LSP conventions: Owned by the project's existing LSP architecture.
- Completion and editor conventions: Governed by existing configuration policies.
- Debugging: Integrated through the existing nvim-dap architecture when explicitly enabled.

The IntelliJ server must not be downloaded automatically as part of normal Neovim startup.

The integration must remain optional and must not introduce unnecessary JVM dependencies into unrelated development environments.

Consequences

The accepted decisions establish the following architectural boundaries:

- "nvim-lspconfig" is an approved dependency for maintained language-server definitions.
- Neovim's native "vim.lsp.config()" and "vim.lsp.enable()" APIs remain the configuration and activation interface for conventional language servers.
- The legacy "require("lspconfig")" interface is not used.
- LuaLS is the initial Stage 09 server and must be installed externally.
- "lazydev.nvim" provides Lua development enhancements but does not manage the LuaLS executable.
- Python language-server support remains deferred to Stage 13.
- Mason is not part of the default configuration or external dependency-management strategy.
- Language-specific server settings belong to the corresponding language pack.
- Shared LSP attachment behavior and keymaps remain configuration-owned.
- Server activation remains explicit. Adopting "nvim-lspconfig" does not enable every server definition it provides.
- "intellij-lsp.nvim" is an optional candidate for Java and Kotlin language intelligence.
- The IntelliJ integration does not replace "nvim-lspconfig" or the native LSP architecture.
- The IntelliJ language server must be provisioned independently.
- Automatic IntelliJ server downloads during Neovim startup are prohibited.
- Java and Kotlin buffers must not receive competing language-server clients.
- JVM-specific configuration must remain isolated from shared LSP behavior.
- The IntelliJ integration must pass its dedicated evaluation before production adoption.
- JetBrains licensing and language-server resource requirements must be documented.
- The plugin inventory, architecture documentation, roadmap, and external-tools documentation must reflect these boundaries.

Validation

Stage 09 must satisfy the following checks before it can be considered complete:

- Confirm that the configuration loads without errors on the minimum supported Neovim version.
- Verify that the LuaLS definition is available through Neovim's native LSP configuration API.
- Confirm that "lua-language-server" is installed and starts successfully in the intended environment.
- Verify that LuaLS attaches to an appropriate Lua buffer and workspace.
- Test diagnostics, hover, and the configured buffer-local navigation mappings.
- Confirm that missing executables or unavailable servers produce clear, actionable errors.
- Run applicable syntax checks, smoke tests, formatting checks, and "git diff --check".
- Record any limitations discovered during live testing.

Successful Lua syntax validation alone does not establish that the LSP workflow operates correctly. A configured server is not considered operational until its startup, buffer attachment, and required capabilities have been verified.

JVM Integration Validation

The IntelliJ integration must complete a separate evaluation before it can be considered production-ready.

The evaluation must include:

- Confirm that the plugin loads correctly through "vim.pack".
- Verify that the plugin supports the project's minimum Neovim version.
- Confirm that the IntelliJ language server is provisioned independently.
- Verify that automatic server downloads are disabled.
- Confirm that a missing server executable produces an actionable error.
- Verify Java and Kotlin project detection.
- Test Maven, Gradle, and Bazel project imports.
- Test multi-module project handling.
- Verify completion, diagnostics, hover, navigation, references, and code actions.
- Verify refactoring and inlay hints.
- Confirm that no competing Java or Kotlin language-server clients attach to the same buffer.
- Verify that existing language-server configurations remain unaffected.
- Test keymap isolation and compatibility with the existing completion workflow.
- Verify that Catppuccin Mocha and existing editor conventions remain unchanged.
- Measure startup overhead, memory consumption, indexing performance, and shutdown behavior.
- Test server recovery and restart behavior.
- Verify Linux, Windows, and macOS compatibility.
- Document licensing requirements and the language-server update procedure.
- Run applicable syntax checks, smoke tests, formatting checks, and "git diff --check".
- Record all limitations and unresolved issues.

The evaluation must use representative Java and Kotlin projects rather than relying exclusively on isolated source files.

Recommended fixtures:

1. Java Maven multi-module project.
2. Mixed Java/Kotlin Gradle project.
3. Java Bazel project.

Successful plugin loading or server startup alone does not establish operational readiness. The integration must demonstrate reliable project import, language intelligence, buffer attachment, and recovery under realistic development conditions.

Follow-up

Implement and validate the Stage 09 workflow using the accepted architecture.

Keep Python language-server support deferred to Stage 13.

Introduce a dedicated JVM evaluation milestone before integrating "intellij-lsp.nvim" into the production configuration.

The JVM evaluation must establish:

- Plugin compatibility and acquisition through "vim.pack".
- External language-server provisioning.
- Licensing and operational requirements.
- Native LSP integration and client isolation.
- Project detection and build-system compatibility.
- Resource consumption and platform compatibility.
- Functional correctness and regression coverage.

Only after the evaluation passes should the project consider accepting the IntelliJ integration as a supported optional JVM capability.

Update the plugin inventory, architecture documentation, roadmap, and external-tools documentation to reflect the final adoption decision.

Revisit this ADR if upstream server definitions, Neovim's supported LSP APIs, JetBrains licensing, plugin maturity, or project requirements change sufficiently to justify reconsidering the dependencies.
