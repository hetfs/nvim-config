# Contributing

Contributions are welcome when they improve the configuration's reliability, maintainability, usability, or language support without compromising its architectural principles.

Every contribution should respect the project's architecture, development roadmap, plugin admission policy, dependency strategy, and testing requirements. Changes should remain consistent with the existing module boundaries and favor Neovim's built-in capabilities wherever practical.

The goal is not simply to add functionality, but to integrate it in a way that remains understandable, modular, reproducible, and maintainable.

## Contribution Principles

When contributing, follow these principles:

- **Keep changes focused:** Make each contribution address a clearly defined problem or improvement. Avoid unrelated refactoring and unnecessary changes.
- **Respect the architecture:** Follow the existing directory structure, module responsibilities, initialization flow, and configuration boundaries.
- **Preserve modularity:** Keep language-specific functionality within its corresponding language modules and shared functionality within the appropriate configuration or plugin modules.
- **Prefer native functionality:** Evaluate Neovim's built-in APIs and existing project capabilities before introducing external plugins or dependencies.
- **Justify new dependencies:** Introduce plugins, external tools, or additional runtime requirements only when they provide a clear benefit that justifies their maintenance and integration costs.
- **Document architectural decisions:** Explain significant design choices, especially when introducing new dependencies, changing module responsibilities, or modifying established workflows.
- **Follow the roadmap:** Align substantial features and architectural changes with the relevant roadmap stage. Avoid marking planned work as complete merely because an initial implementation exists.
- **Maintain cross-platform compatibility:** Consider Windows, Linux, and macOS behavior wherever a change affects shared configuration or installation workflows.
- **Validate changes:** Run the appropriate syntax checks, static analysis, formatting checks, smoke tests, and feature-specific tests.
- **Verify actual behavior:** Test interactive functionality in Neovim rather than relying exclusively on successful configuration loading or registration.

## Understanding the Project Architecture

Before modifying the configuration, review the relevant documentation and existing implementation.

In particular:

- `docs/architecture/architecture.md` describes the project's architectural principles and module organization.
- `docs/architecture/roadmap.md` defines the planned development stages and their acceptance status.
- `docs/architecture/plugin-inventory.md` documents the plugin inventory.
- `docs/architecture/dependencies.md` describes dependency management and external tooling.
- `docs/decisions/` contains documented architectural decisions.

Follow the established separation of responsibilities:

| Location | Responsibility |
|---|---|
| `init.lua` | Configuration entry point |
| `lua/config/` | Shared configuration, core behavior, keymaps, options, formatting, and common integrations |
| `lua/plugins/` | Plugin specifications and plugin-specific configuration |
| `lua/langs/` | Language-specific tooling, configuration, and workflows |
| `lua/lsp/servers/` | Server-specific LSP configuration |
| `scripts/` | Validation, tests, installation, and dependency provisioning |
| `docs/` | Architecture, decisions, installation guides, and technical documentation |

Do not place functionality in a module simply because it is convenient. Choose the location that reflects the responsibility and scope of the feature.

For example:

- Shared keymaps belong in the appropriate shared configuration module.
- Language-specific keymaps and workflows belong in the corresponding language module.
- Plugin initialization belongs in the relevant plugin specification.
- Server-specific LSP settings belong in `lua/lsp/servers/`.
- Reusable behavior should not be duplicated across unrelated language modules when it can reasonably be implemented as shared functionality.

## Evaluating New Features and Dependencies

Before implementing a feature, determine whether the required functionality already exists in Neovim or within the project.

Use the following evaluation order:

1. Check Neovim's built-in APIs and capabilities.
2. Check the existing configuration modules for reusable functionality.
3. Check whether an already-installed plugin provides the required capability.
4. Evaluate external plugins or tools only when the existing alternatives are insufficient.

A new plugin or external dependency should have a clear architectural justification.

When proposing one, consider:

- What problem does it solve?
- Can Neovim provide the functionality natively?
- Does the project already have an equivalent capability?
- Does it introduce additional external dependencies?
- Is it actively maintained and compatible with the supported Neovim version?
- Does it introduce unnecessary complexity or overlapping functionality?
- How will it be configured, tested, documented, and maintained?

Avoid introducing dependencies for convenience when a simpler native implementation is sufficient.

## Implementation Guidelines

Contributions should follow the existing coding style and implementation patterns.

For Lua changes:

- Keep modules focused on a clearly defined responsibility.
- Prefer explicit configuration over hidden side effects.
- Use Neovim's native APIs where appropriate.
- Avoid unnecessary global state.
- Avoid duplicating shared functionality.
- Handle missing optional dependencies gracefully where appropriate.
- Keep initialization predictable and compatible with the existing startup sequence.
- Ensure that plugin-dependent functionality does not execute before its required plugin is available.

For language integrations:

- Keep language-specific configuration within the corresponding `lua/langs/` module.
- Reuse shared configuration and tooling where practical.
- Separate language-server configuration, formatting, linting, debugging, and other workflows according to their responsibilities.
- Document external tools and runtime requirements.
- Verify that the integration works with the actual executable and project environment.

For plugin contributions:

- Follow the existing plugin specification structure.
- Keep plugin configuration isolated from unrelated functionality.
- Avoid adding plugins that duplicate existing capabilities.
- Consider startup cost, lazy-loading behavior, dependencies, and maintenance implications.
- Update the plugin inventory and relevant documentation when the plugin set changes.

For Windows dependency provisioning:

- Follow the existing modular PowerShell structure.
- Keep shared dependency infrastructure separate from individual dependency modules.
- Resolve module paths relative to the appropriate script location.
- Preserve strict error handling and dependency verification.
- Ensure that installation and verification logic accurately reflects the tools required by the configuration.

## Documentation Requirements

Documentation should be updated whenever a contribution changes user-facing behavior, installation requirements, dependencies, architecture, or development workflows.

Depending on the change, update the relevant documentation:

- Architecture changes belong in `docs/architecture/architecture.md`.
- Planned work and stage acceptance belong in `docs/architecture/roadmap.md`.
- New or modified language integrations belong in their corresponding language documentation.
- Plugin additions or removals belong in `docs/architecture/plugin-inventory.md`.
- External tool requirements belong in `docs/architecture/dependencies.md` or the relevant tool documentation.
- Platform-specific installation changes belong in the corresponding installation guide.
- Significant design decisions should be recorded in `docs/decisions/`.

Documentation should describe the actual implementation rather than planned or assumed behavior.

Keep examples, dependency lists, installation instructions, and configuration paths consistent with the current repository.

## Testing and Validation

Run the checks relevant to the files and functionality being changed.

Validation should be appropriate to the scope of the contribution and may include:

- Lua syntax validation.
- Lua static analysis.
- Lua formatting checks.
- PowerShell syntax and execution checks.
- Shell script validation.
- Markdown linting.
- Configuration startup and smoke tests.
- Language-specific integration tests.
- Plugin-specific tests.
- Interactive behavior verification.

Do not assume that passing one validation step proves that every aspect of a feature works.

For example:

- Syntax validation confirms that source files can be parsed.
- Static analysis identifies potential code issues.
- Formatting checks verify consistency with the configured style.
- Smoke tests help establish that the configuration can load.
- Feature-specific tests verify particular implementation paths.
- Interactive testing confirms that the functionality behaves correctly in actual use.

When a change affects multiple platforms, validate the relevant platform-specific behavior wherever possible. If a platform cannot be tested, document that limitation rather than implying that cross-platform behavior has been verified.

## Behavioral Acceptance

The project distinguishes between three separate levels of completion:

1. **Implementation:** The required code, configuration, or integration has been added.
2. **Configuration loading:** The relevant modules load successfully, and the expected configuration or registrations are established.
3. **Behavioral acceptance:** The functionality has been exercised in its intended environment and produces the expected result.

These levels must not be treated as interchangeable.

In particular:

- Adding an LSP server configuration does not prove that the server starts or provides working language features.
- Registering a formatter does not prove that formatting works on an actual buffer.
- Defining a keymap does not prove that the mapped action works correctly.
- Registering a Tree-sitter parser does not prove that parsing and highlighting work for the intended language.
- Adding a debugger adapter does not prove that debugging sessions can start and execute correctly.
- Loading a plugin successfully does not prove that its configured functionality works.
- Adding an external dependency to an installation script does not prove that it installs and operates correctly.

A feature should only be considered behaviorally accepted after its expected behavior has been verified.

When interactive verification is required, test the actual workflow in Neovim using representative files, buffers, projects, or runtime environments.

## Roadmap and Completion Status

Contributions that implement roadmap features should follow the acceptance criteria associated with the relevant stage.

Do not mark a roadmap stage complete solely because:

- Its implementation has been added.
- Its modules load without errors.
- Its dependencies have been installed.
- Its registrations or mappings are present.
- Its configuration passes syntax validation.

Completion should reflect the actual acceptance requirements of the stage.

If implementation is complete but behavioral verification remains outstanding, preserve that distinction in the roadmap and related documentation.

If a contribution changes the scope or acceptance criteria of an existing stage, update the roadmap to reflect the change and document any significant architectural implications.

## Pull Request Expectations

A contribution should clearly explain what changed and why.

When submitting a pull request, include:

- **Purpose:** Describe the problem being addressed or the improvement being introduced.
- **Scope:** Identify the affected modules, integrations, scripts, or documentation.
- **Implementation:** Summarize the approach and any relevant architectural decisions.
- **Dependencies:** Identify newly introduced, modified, or removed dependencies.
- **Validation:** List the checks and tests performed.
- **Behavioral verification:** Explain which workflows were exercised and their observed results.
- **Limitations:** Disclose untested platforms, incomplete behavior, known issues, or outstanding acceptance requirements.
- **Documentation:** Identify the documentation updated alongside the implementation.

Keep pull requests focused and avoid combining unrelated changes.

If a contribution is intentionally incomplete, clearly describe what remains to be implemented or verified. Do not present unfinished work as behaviorally accepted.

## Final Contribution Checklist

Before considering a contribution ready for review, verify the applicable items:

- [ ] The change addresses a clearly defined problem or improvement.
- [ ] Existing architecture and module boundaries are preserved.
- [ ] Native alternatives were evaluated before introducing dependencies.
- [ ] New dependencies have a clear justification.
- [ ] Existing functionality has not been unintentionally duplicated or broken.
- [ ] Relevant documentation has been updated.
- [ ] Appropriate syntax, static analysis, and formatting checks have been performed.
- [ ] Relevant smoke tests and feature-specific tests have been performed.
- [ ] Interactive behavior has been verified where applicable.
- [ ] Cross-platform limitations have been identified.
- [ ] Roadmap status accurately reflects implementation and acceptance.
- [ ] Outstanding issues and unverified behavior are clearly documented.

The central contribution principle is simple:

**Implementation is not acceptance. Configuration loading is not behavioral verification.**

A contribution is complete only when its implementation, integration, documentation, and required behavioral acceptance have been addressed.
