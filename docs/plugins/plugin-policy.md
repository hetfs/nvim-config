# Plugin Policy

## Purpose

This document defines the principles, evaluation criteria, lifecycle rules, and validation requirements governing plugin selection and integration in `nvim-config`.

The project follows a **native-first, selective-plugin approach**. Neovim's built-in capabilities take priority. Plugins are introduced only when they provide meaningful functionality that cannot be adequately achieved through native APIs, existing configuration modules, or already accepted integrations.

Every plugin must have a clear purpose, demonstrate architectural value, and justify the maintenance and dependency costs it introduces.

The objective is to maintain a focused, reliable, and modular configuration without unnecessary plugin dependencies or overlapping functionality.

This policy governs:

- Plugin evaluation, admission, and rejection.
- Plugin installation, activation, and configuration.
- Architectural ownership and module boundaries.
- Dependency and compatibility requirements.
- Loading and initialization decisions.
- Testing and behavioral acceptance.
- Plugin replacement, retirement, and documentation.

> **Approval is not installation. Installation is not activation. Activation is not behavioral acceptance.**

These are separate decisions and must be evaluated independently.

## 1. Core Principles

Plugin decisions follow these principles:

- **Native-first:** Prefer Neovim's built-in APIs and functionality whenever they adequately satisfy the requirement.
- **Purpose-driven selection:** Every plugin must address a concrete requirement or provide a meaningful improvement.
- **Architectural consistency:** Integrations must respect established module boundaries, initialization responsibilities, and configuration conventions.
- **Minimal dependencies:** Avoid unnecessary runtime dependencies, external executables, and overlapping functionality.
- **Maintainability:** Prefer solutions that are understandable, replaceable, and practical to maintain.
- **Explicit integration:** Plugin installation, module activation, and feature configuration must be handled deliberately.
- **Predictable initialization:** Plugin setup must remain understandable, ordered, and compatible with the startup architecture.
- **Evidence-based decisions:** Admission, replacement, and retirement must be supported by technical evaluation and appropriate testing.

## 2. Plugin Evaluation Criteria

Every plugin candidate must be evaluated before admission. Popularity, adoption by other distributions, or the availability of an attractive feature is not sufficient justification.

### 2.1 Architectural fit

Determine whether the plugin belongs in the project's architecture and complements existing functionality.

Evaluate:

- Whether it addresses a genuine project requirement.
- Whether it fits the existing module organization.
- Whether its responsibilities belong in a shared configuration module, plugin module, or language-specific integration.
- Whether it duplicates native functionality or an existing plugin.
- Whether it introduces unnecessary coupling or initialization complexity.
- Whether its integration can preserve established ownership boundaries.

A plugin should not be admitted when its functionality cannot be integrated cleanly without compromising the architecture.

### 2.2 Necessity and native alternatives

Evaluate alternatives in the following order:

1. Neovim's built-in functionality and APIs.
2. Existing shared configuration modules.
3. Features already provided by accepted plugins.
4. New plugins when existing alternatives are insufficient.

A candidate must provide a meaningful advantage over available alternatives, such as improved functionality, usability, integration, or maintainability.

Avoid introducing plugins that merely wrap native functionality without providing sufficient additional value.

### 2.3 Configuration complexity and replaceability

Evaluate the effort required to configure, maintain, troubleshoot, and eventually replace the plugin.

Consider:

- Configuration complexity and the number of required options.
- Integration with existing keymaps, commands, autocmds, and workflows.
- Whether extensive customization or workarounds are necessary.
- Whether its behavior can be isolated behind a focused configuration module.
- Whether it can be replaced by native APIs or another suitable solution.
- Whether removing it would destabilize unrelated functionality.

Prefer integrations that provide useful functionality without disproportionate configuration or long-term maintenance costs.

### 2.4 Dependencies and external executables

Identify all required, optional, runtime, and build-time dependencies.

Consider:

- Minimum required Neovim version and API compatibility.
- Lua and other runtime dependencies.
- External executables and system libraries.
- Platform-specific installation requirements.
- Dependency provisioning and verification responsibilities.
- Whether another project feature already requires the dependency.

External tools must be documented and integrated into the appropriate dependency provisioning workflow when necessary.

Avoid introducing dependencies that create unnecessary installation complexity or undermine reproducibility.

Neovim startup must not silently install or update external executables.

### 2.5 Maintenance and compatibility

Evaluate the plugin's maintenance status and compatibility with the project's supported environment.

Consider:

- Upstream maintenance and development activity.
- Releases, issue handling, and documented support.
- Compatibility with the minimum supported Neovim version.
- Compatibility with the Lua runtime and APIs used by the configuration.
- Known stability issues, regressions, and breaking changes.
- Dependencies on deprecated or unstable interfaces.

A plugin's popularity is not evidence of compatibility or long-term reliability.

Compatibility must be evaluated against the project's supported Neovim version, not merely the latest available release.

**Minimum supported version: Neovim 0.12.0.**

## 3. Plugin Admission

A plugin becomes an accepted project dependency only after its purpose, compatibility, architectural fit, and maintenance implications have been evaluated.

Admission must establish:

- The functionality and responsibility assigned to the plugin.
- Why native alternatives and existing integrations are insufficient.
- Its architectural location and integration boundaries.
- Its required and optional dependencies.
- Its compatibility with the minimum supported Neovim version.
- Its installation, configuration, and activation requirements.
- Its testing and behavioral acceptance criteria.
- Its roadmap assignment, where applicable.
- Its official upstream repository and maintenance considerations.

Admission establishes architectural approval. It does not automatically authorize immediate activation or establish that implementation and behavioral acceptance are complete.

### 3.1 Admission decisions

Use the following distinctions when recording plugin decisions:

| Decision | Meaning |
|---|---|
| Accepted | Approved for a defined project purpose and architectural role. |
| Candidate | Under evaluation; not approved for installation. |
| Deferred | Deliberately postponed pending a later stage or additional evidence. |
| Rejected | Evaluated and not selected for the current architecture. |
| Retired | Previously accepted but removed from the active architecture. |

These decisions should be reflected in the plugin inventory and roadmap where applicable.

## 4. Plugin Management

The project uses Neovim's native `vim.pack` API for plugin management.

The following rules apply:

- Do not introduce `lazy.nvim` or another plugin manager as an alternative installation or orchestration mechanism.
- Keep plugin specifications and configuration within `lua/plugins/`.
- Follow the repository's existing naming and module organization.
- Keep plugin setup explicit and predictable.
- Avoid duplicate specifications for shared upstream repositories.
- Prefer native `vim.pack` functionality over unnecessary plugin-management abstractions.
- Verify plugin-management behavior against the minimum supported Neovim version.

Plugin ownership must remain clear. A plugin module should declare and configure its integration without duplicating shared initialization or dependency declarations unnecessarily.

## 5. Installation, Activation, and Configuration

Plugin installation, module activation, and feature configuration are separate concerns.

| Concern | Responsibility |
|---|---|
| Installation | Determines whether the plugin is available in the local Neovim environment. |
| Module activation | Determines whether the plugin's configuration module is loaded by the startup configuration or an explicit conditional path. |
| Feature configuration | Determines how the plugin behaves, including options, commands, keymaps, events, and integrations. |

The presence of an installed plugin does not imply that its configuration is active.

Likewise, loading a configuration module does not prove that the plugin initializes correctly or that its functionality works.

This separation makes plugin behavior easier to reason about, test, troubleshoot, and maintain.

### 5.1 Conditional integrations

Optional integrations may be controlled through explicit configuration conditions.

For example, optional AI providers can be independently enabled through the project's AI configuration rather than being coupled to language-pack activation.

Conditional initialization must:

- Have an explicit activation condition.
- Avoid initializing disabled integrations.
- Handle unavailable optional dependencies appropriately.
- Report relevant initialization failures clearly.
- Preserve the availability of unrelated core functionality.

Do not describe a conditional integration as unconditionally loaded.

## 6. Loading and Lazy-Loading Policy

Plugin loading must remain compatible with the project's initialization architecture and minimum supported Neovim version.

The project retains eager plugin loading through Stage 15. Lazy loading is deferred to its assigned roadmap stage and must not be introduced prematurely as an assumed optimization.

Before adopting lazy loading:

- Establish a validated eager-loading baseline.
- Measure startup performance to identify meaningful opportunities.
- Verify required APIs against the minimum supported Neovim version.
- Evaluate plugin dependencies and initialization order.
- Identify commands, keymaps, events, and modules that must trigger loading.
- Check interactions between plugins and shared configuration.
- Test startup and deferred initialization.
- Verify actual user workflows for missing triggers or initialization failures.

Lazy loading should be introduced only when its behavior can be validated reliably.

Do not sacrifice predictable initialization or feature availability for startup improvements that have not been demonstrated.

## 7. Plugin Configuration Guidelines

Plugin configuration must follow the project's existing conventions.

- Keep each plugin module focused on its assigned responsibility.
- Avoid mixing unrelated plugin configurations.
- Keep shared behavior in appropriate shared configuration modules.
- Use native Neovim APIs for integration where practical.
- Avoid unnecessary global state and hidden initialization side effects.
- Document non-obvious configuration and compatibility decisions.
- Handle optional dependencies and unavailable executables appropriately.
- Avoid configuring features the project does not use.
- Ensure keymaps, commands, and autocmds do not conflict with existing functionality.
- Preserve explicit initialization order where integrations depend on one another.

When multiple plugins cooperate to provide a feature, their responsibilities and initialization requirements must remain clear.

### 7.1 Shared repositories and dependencies

Some upstream repositories provide multiple independent modules or shared dependencies.

For example, multiple Mini modules may use the same `mini.nvim` repository. Install the repository once and configure individual modules independently.

The same principle applies to shared dependencies such as `plenary.nvim` and `nvim-nio`.

Do not create duplicate plugin specifications for the same upstream repository simply to support additional integrations.

Each module or dependency must retain a clear ownership and configuration boundary.

### 7.2 Keymap ownership

Keymaps are part of the integration architecture.

- Shared mappings belong in `lua/config/keymaps.lua`.
- Language-specific mappings belong in the corresponding language modules.
- Buffer-local mappings should be used when functionality depends on an attached buffer or language server.
- Plugin-specific mappings must not silently replace established workflows.
- Existing leader-key namespaces should be preserved.
- Plugin-provided default mappings must be explicitly retained, disabled, or replaced.

Inspect mappings with `:verbose nmap` or `:verbose xmap` when investigating ownership or collisions.

A registered mapping does not establish that its associated operation works.

## 8. External Dependencies

External executables are managed separately from Neovim plugins.

Examples include:

- Language servers.
- Formatters and linters.
- Debug adapters.
- Compilers and build tools.
- Git utilities.
- Shell utilities.
- Documentation and rendering tools.
- AI model servers and related services.

Their installation, verification, and platform-specific requirements belong in the dependency documentation and corresponding installation workflows.

The project does not use Mason as its default external-tool installation mechanism.

Plugin configuration may detect or use an external executable, but it must not silently provision system dependencies during Neovim startup.

Optional external services must also remain optional to the core editing environment.

## 9. Testing and Behavioral Acceptance

Plugin integration must be validated at the appropriate level. Validation should cover the actual functionality expected from the integration rather than stopping at installation or module loading.

Depending on the plugin, checks may include:

- Plugin installation and availability.
- Configuration module loading.
- Dependency availability.
- API and version compatibility.
- Plugin health checks.
- Keymap and command registration.
- Event and initialization behavior.
- Integration with related plugins and language modules.
- Interactive functionality.
- Regression testing.

These checks establish different levels of confidence and must not be treated as interchangeable.

For example:

- An installed plugin does not prove that its configuration loads.
- A configuration module loading successfully does not prove that plugin initialization succeeds.
- A registered keymap does not prove that its action works.
- An available command does not prove that the associated workflow completes successfully.
- A successful smoke test does not necessarily establish interactive acceptance.

Behavioral acceptance requires testing the actual functionality in Neovim.

Where a plugin supports multiple workflows, test the workflows relevant to the project's intended usage.

### 9.1 Evidence and acceptance

Acceptance claims must be supported by appropriate evidence.

| Evidence | What it establishes |
|---|---|
| Plugin specification | The repository declares the plugin. |
| Configuration module | Plugin configuration exists. |
| Startup reference | The module is requested by the startup configuration. |
| Successful startup | The tested startup path completes successfully. |
| Health check | Applicable plugin health checks pass. |
| Mapping or command inspection | Expected interfaces are registered. |
| Behavioral test | The intended functionality works in actual use. |
| Regression test | Existing workflows remain intact. |
| Stage acceptance | The applicable roadmap criteria are satisfied. |

Implementation status, runtime activation, and behavioral acceptance must be recorded separately.

## 10. Roadmap Integration

Plugin admission and implementation must remain aligned with `docs/architecture/roadmap.md`.

An accepted plugin may be deferred to its assigned roadmap stage. Admission does not mean that implementation, configuration, or behavioral acceptance is complete.

A plugin assigned to a future stage must be documented as planned or accepted for future integration rather than presented as an active, fully implemented feature.

Roadmap completion must reflect the applicable implementation and behavioral acceptance requirements.

Changes to plugin scope, dependencies, or integration strategy must be reflected in the roadmap and relevant architectural documentation.

## 11. Plugin Retirement and Replacement

Plugins are not permanent dependencies.

A plugin may be retired, replaced, or have its scope reduced when technical evidence justifies the change.

Reasons may include:

- Neovim introduces equivalent or better native functionality.
- The plugin becomes unmaintained or incompatible.
- Its dependency requirements become unreasonable.
- Its functionality is duplicated by another accepted integration.
- Its configuration becomes disproportionately complex.
- A simpler or more reliable implementation becomes available.
- It no longer serves an active project requirement.

Before retiring or replacing a plugin:

1. Identify the functionality it currently provides.
2. Evaluate native and existing project alternatives.
3. Determine the impact on dependent modules and workflows.
4. Plan the replacement or removal.
5. Update plugin specifications and dependency provisioning as necessary.
6. Update the plugin inventory and relevant documentation.
7. Verify that affected functionality continues to work.
8. Update roadmap status where applicable.

Do not remove a plugin solely because a newer alternative exists. A replacement must demonstrate a meaningful improvement and preserve required functionality.

## 12. Documentation and Inventory

The plugin inventory is the authoritative reference for plugin selection, upstream repositories, architectural responsibilities, and implementation and activation status.

Maintain `docs/architecture/plugin-inventory.md` whenever plugins are added, removed, replaced, disabled, or materially changed.

Document relevant information, including:

- Plugin purpose and responsibilities.
- Official upstream repository.
- Architectural location and ownership.
- Required and optional dependencies.
- Installation and activation status.
- Compatibility and maintenance considerations.
- Roadmap assignment.
- Testing and behavioral acceptance status.

Keep the inventory consistent with actual plugin specifications, configuration modules, startup references, and validation evidence.

Relevant architectural and dependency documentation must also be updated when a plugin decision affects those areas.

Documentation must describe the actual repository state rather than planned or assumed behavior.

## 13. Policy Maintenance

Review this policy when:

- The plugin-management strategy changes.
- The minimum supported Neovim version changes.
- The project's module organization changes.
- Dependency provisioning responsibilities change.
- Loading or initialization policy changes.
- Plugin admission or retirement criteria need clarification.

Review the plugin inventory separately whenever individual plugin decisions or implementation statuses change.

This policy defines the rules for making and maintaining plugin decisions; the inventory records the resulting decisions and their current status.

## 14. Final Policy

The project admits plugins because they provide a justified architectural benefit, not because they are popular, convenient to install, or commonly included in other configurations.

The preferred approach remains:

- Native Neovim capabilities first.
- Explicit plugin management through `vim.pack`.
- Clear module ownership and responsibilities.
- Minimal and justified dependencies.
- Predictable initialization.
- Independent language and plugin responsibilities.
- Separate installation, activation, and configuration decisions.
- Evidence-based admission, replacement, and retirement.
- Behavioral verification before stage completion.

**Every plugin must justify its place in the configuration. Every integration must have a clear owner. Every acceptance claim must be supported by evidence.**
