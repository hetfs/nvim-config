# Plugin Policy

The project follows a **native-first, selective-plugin approach**. Plugins extend Neovim's capabilities where they provide meaningful functionality, but they are not introduced simply because they are popular, widely used, or included in other Neovim distributions.

Every plugin must have a clear purpose, demonstrate architectural value, and justify the maintenance and dependency costs it introduces.

The objective is to maintain a focused, reliable, and modular configuration that makes effective use of Neovim's built-in capabilities without unnecessary plugin dependencies.

## Core Principles

Plugin decisions follow these principles:

- **Native-first:** Prefer Neovim's built-in APIs and functionality whenever they adequately satisfy the requirement.
- **Purpose-driven selection:** Every plugin must address a clearly identified requirement or provide a meaningful improvement.
- **Architectural consistency:** Plugin integration must respect the project's module boundaries, initialization flow, and configuration conventions.
- **Minimal dependencies:** Avoid plugins that introduce unnecessary dependencies, external executables, or overlapping functionality.
- **Maintainability:** Prefer solutions that are understandable, replaceable, and practical to maintain.
- **Explicit integration:** Plugin installation, module activation, and feature configuration are separate decisions and must be handled deliberately.
- **Evidence-based decisions:** Plugin admission, replacement, and retirement should be supported by technical evaluation rather than popularity or personal preference.

## Plugin Evaluation Criteria

Every plugin candidate should be evaluated against the following criteria before admission.

### 1. Architectural Fit

Determine whether the plugin belongs in the project's architecture and whether its functionality complements existing modules.

Evaluate:

- Whether it addresses a genuine configuration requirement.
- Whether it fits the existing module organization.
- Whether it introduces responsibilities that belong in shared configuration or language-specific modules.
- Whether it duplicates functionality already provided by another plugin or native Neovim APIs.
- Whether its integration introduces unnecessary coupling or initialization complexity.

A plugin should not be accepted if its functionality cannot be integrated cleanly without compromising established architectural boundaries.

### 2. Configuration Complexity and Replaceability

Evaluate the effort required to configure, maintain, troubleshoot, and eventually replace the plugin.

Consider:

- Configuration complexity and the number of required options.
- Integration with existing keymaps, commands, autocmds, and workflows.
- Whether the plugin requires extensive customization or workarounds.
- Whether its behavior can be isolated behind a small configuration module.
- Whether its functionality can be replaced by native APIs or another suitable solution.

Prefer plugins that provide useful functionality without requiring disproportionate configuration or long-term maintenance.

### 3. Dependencies and External Executables

Identify all runtime, build-time, and optional dependencies introduced by the plugin.

Consider:

- Required Neovim version and API compatibility.
- Lua or other runtime dependencies.
- External executables and system libraries.
- Platform-specific installation requirements.
- Dependency installation and verification responsibilities.
- Whether the dependency is already required by another project feature.

External dependencies should be documented and integrated into the appropriate dependency provisioning workflow when necessary.

Avoid introducing a plugin whose dependency requirements create unnecessary installation complexity or undermine reproducibility.

### 4. Maintenance and Compatibility

Evaluate the plugin's maintenance status and compatibility with the project's supported environment.

Consider:

- Whether the project is actively maintained.
- Recent releases, development activity, and issue handling.
- Compatibility with the minimum supported Neovim version.
- Compatibility with the Lua runtime and APIs used by the configuration.
- Known stability issues, regressions, and breaking changes.
- Whether the plugin depends on deprecated or unstable interfaces.

A plugin's popularity is not evidence of compatibility or long-term reliability.

Compatibility must be evaluated against the project's supported Neovim version, not merely the latest available release.

### 5. Necessity and Native Alternatives

Determine whether the plugin provides functionality that the project genuinely needs.

Evaluate alternatives in this order:

1. Neovim's built-in functionality and APIs.
2. Existing shared configuration modules.
3. Existing accepted plugins.
4. New plugins when the alternatives are insufficient.

A plugin should provide a meaningful advantage over available alternatives, such as substantially better functionality, usability, integration, or maintainability.

Avoid introducing plugins that simply wrap native functionality without providing sufficient additional value.

### Plugin Admission

A plugin becomes an accepted project dependency only after its purpose, compatibility, architectural fit, and maintenance implications have been evaluated.

Acceptance should establish:

- The functionality the plugin is responsible for.
- Why native alternatives are insufficient.
- Its architectural location and integration boundaries.
- Its required and optional dependencies.
- Its compatibility with the minimum supported Neovim version.
- Its configuration and activation requirements.
- The relevant testing and behavioral acceptance criteria.
- The roadmap stage assigned to its implementation or adoption.

An accepted plugin is not automatically an immediately activated feature.

Plugin admission, installation, module activation, and feature configuration are distinct decisions. Each must be handled according to the project's architecture and roadmap.

### Plugin Management

The project uses Neovim's native `vim.pack` API for plugin management.

Do not introduce an additional plugin manager as an alternative installation or orchestration mechanism.

Plugin specifications and their configuration belong in `lua/plugins/`, following the existing naming and module organization.

Plugin management should remain explicit and consistent with the supported Neovim version.

Avoid unnecessary abstractions that duplicate functionality already provided by `vim.pack` or make plugin ownership difficult to understand.

### Installation, Activation, and Configuration

Plugin installation, module activation, and feature configuration must remain separate concerns.

- **Installation:** Determines whether a plugin is available in the local Neovim environment.
- **Module activation:** Determines whether the plugin's configuration module is loaded and integrated into the configuration.
- **Feature configuration:** Determines how the plugin behaves, including its options, commands, keymaps, events, and integrations.

The presence of an installed plugin does not imply that its configuration is active.

Likewise, successfully loading a plugin specification does not establish that its functionality is configured correctly or works as expected.

This separation makes plugin behavior easier to reason about, test, troubleshoot, and maintain.

### Loading and Lazy-Loading Policy

Plugin loading behavior must remain compatible with the project's initialization architecture and minimum supported Neovim version.

Lazy-loading is deferred to its assigned roadmap stage. It should not be introduced prematurely or treated as an automatic optimization for every plugin.

Before adopting lazy-loading:

- Verify that the required APIs are available in the minimum supported Neovim version.
- Evaluate plugin dependencies and initialization order.
- Identify commands, keymaps, events, and modules that must trigger loading.
- Check interactions between plugins and shared configuration.
- Verify that startup and deferred loading behave correctly.
- Test actual user workflows to identify missing triggers or initialization failures.

Lazy-loading should be introduced only when its behavior can be validated reliably.

Do not sacrifice predictable initialization or feature availability for startup-time improvements that have not been demonstrated.

### Plugin Configuration Guidelines

Plugin configuration should follow the project's existing conventions.

- Keep each plugin's configuration focused on its responsibility.
- Avoid mixing unrelated plugin configurations.
- Keep shared functionality outside individual plugin modules when appropriate.
- Use native Neovim APIs for integration where practical.
- Avoid unnecessary global state and hidden initialization side effects.
- Document non-obvious configuration decisions.
- Handle optional dependencies and unavailable executables appropriately.
- Avoid configuring features that the project does not use.
- Ensure keymaps, commands, and autocmds do not conflict with existing functionality.

When multiple plugins cooperate to provide a feature, their responsibilities and initialization requirements should remain clear.

### Testing and Behavioral Acceptance

Plugin integration must be tested at the appropriate level.

Validation may include:

- Plugin installation and availability.
- Configuration module loading.
- Dependency availability.
- API and version compatibility.
- Keymap and command registration.
- Event and initialization behavior.
- Integration with related plugins and language modules.
- Actual interactive functionality.

These checks establish different levels of confidence and must not be treated as interchangeable.

For example:

- A plugin being installed does not prove that its configuration loads.
- A configuration module loading successfully does not prove that the plugin initializes correctly.
- A keymap being registered does not prove that its action works.
- A plugin command being available does not prove that the associated workflow completes successfully.

Behavioral acceptance requires testing the actual functionality in Neovim.

Where a plugin supports multiple workflows, test the workflows relevant to the project's intended usage.

### Roadmap Integration

Accepted plugins may be deferred to their assigned roadmap stages.

Admission does not mean that implementation, configuration, or behavioral acceptance is complete.

A plugin assigned to a future stage should remain documented as planned or accepted for future integration rather than being presented as an active, fully implemented feature.

Roadmap completion must reflect the applicable implementation and behavioral acceptance requirements.

Changes to plugin scope, dependencies, or integration strategy should be reflected in the roadmap and relevant architectural documentation.

### Plugin Retirement and Replacement

Plugins are not permanent dependencies.

A plugin may be retired, replaced, or have its scope reduced when technical evidence justifies the change.

Reasons may include:

- Neovim introduces equivalent or better native functionality.
- The plugin becomes unmaintained or incompatible.
- Its dependency requirements become unreasonable.
- Its functionality is duplicated by another accepted plugin.
- Its configuration becomes disproportionately complex.
- A simpler or more reliable implementation becomes available.
- The plugin no longer serves an active project requirement.

Before retiring or replacing a plugin:

1. Identify the functionality currently provided by it.
2. Evaluate native and existing project alternatives.
3. Determine the impact on dependent modules and workflows.
4. Plan the replacement or removal.
5. Update plugin specifications and dependency provisioning as necessary.
6. Update documentation and the plugin inventory.
7. Verify that affected functionality continues to work.
8. Update roadmap status where applicable.

Do not remove a plugin solely because a newer alternative exists. The replacement must demonstrate a meaningful improvement and preserve required functionality.

### Documentation and Inventory

The plugin inventory should accurately represent the project's plugin decisions and implementation status.

Update `docs/architecture/plugin-inventory.md` when plugins are added, removed, replaced, or materially changed.

Document relevant information, including:

- Plugin purpose and responsibilities.
- Architectural location.
- Dependencies and external requirements.
- Integration status.
- Roadmap assignment.
- Important compatibility or maintenance considerations.

Keep the inventory consistent with the actual plugin specifications and configuration modules.

### Final Policy

A plugin is accepted because it provides a justified architectural benefit, not because it is popular or convenient to install.

The project prioritizes native Neovim capabilities, explicit integration, minimal dependencies, predictable initialization, and maintainable configuration.

**Every plugin must justify its place in the configuration, and every integration must be validated against the project's supported environment and behavioral requirements.**
