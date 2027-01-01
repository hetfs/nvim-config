# Engineering Remediation and Release Readiness — HETFS Neovim Configuration

> **Document control**
> - Document: `docs/decisions/TODO.md`
> - Status: `Active remediation plan`
> - Ownership: `HETFS`
> - Repository: `https://github.com/hetfs/nvim-config`
> - Scope: `Architecture, code quality, reliability, reproducibility, security, testing, performance, and release readiness`
> - Maintenance rule: `Update this document as remediation work progresses. Do not create separate competing fix lists. New findings must be verified and incorporated here, and completed items must retain enough context to explain what was changed and how it was validated.`

## 1. Purpose

This document is the authoritative record of outstanding engineering work for HETFS Neovim Configuration.

It consolidates findings from repository reviews, architectural decisions, implementation audits, testing gaps, and distribution-readiness assessments.

All implementation work must be based on the current repository state. Findings must be verified before modification, and completed work must satisfy its acceptance criteria.

The objective is to improve reliability and maintainability without unnecessarily replacing established architectural decisions.

## 2. Working conventions

### 2.1. Status

| Marker | Meaning |
|---|---|
| `[ ]` | Open |
| `[~]` | In progress |
| `[x]` | Completed |
| `[!]` | Blocked, with an explanation |

### 2.2. Priority

| Priority | Meaning |
|---|---|
| P0 | Critical distribution blocker or confirmed high-impact defect |
| P1 | Important reliability, security, or architectural improvement |
| P2 | Maintainability, testing, performance, and compatibility improvement |
| P3 | Documentation, housekeeping, and optional refinement |

### 2.3. Definition of completion

An item is complete only when:

- Its implementation has been reviewed.
- Relevant tests have been added or updated.
- Acceptance criteria have been satisfied.
- Existing functionality has been validated.
- Relevant documentation has been updated.
- Required CI checks pass.

Do not mark an item complete merely because its code has been changed.

### 2.4. Evidence policy

Every finding must be classified as one of:

| Classification | Meaning |
|---|---|
| Confirmed | Directly verified in the current repository |
| Requires investigation | A potential defect or architectural concern that needs further validation |
| Decision required | A design choice that must be agreed upon before implementation |
| Resolved | Already corrected in the current repository |

Do not introduce changes based on outdated review findings.

## 3. P0 — Critical reliability and distribution blockers

### 3.1. Establish reproducible plugin revisions

- **Status:** `[ ]`
- **Priority:** P0

**Affected areas:** `lua/plugins/*.lua`, repository root, plugin provisioning, plugin policy documentation, CI workflows

**Problem:** Plugin declarations use native `vim.pack` specifications, but the repository does not currently commit a complete `nvim-pack-lock.json`. Without a reproducible revision contract, two installations performed at different times may resolve different plugin versions.

**Required work:**

- [ ] Establish the native `vim.pack` lockfile workflow.
- [ ] Generate and commit `nvim-pack-lock.json`.
- [ ] Verify that the lockfile is not excluded by `.gitignore`.
- [ ] Review all plugin declarations for explicit and consistent names.
- [ ] Establish when a plugin requires a version constraint or revision pin.
- [ ] Document the distinction between version constraints and resolved revisions.
- [ ] Document deliberate plugin update procedures.
- [ ] Document rollback procedures.
- [ ] Ensure normal startup does not unexpectedly modify the lockfile.
- [ ] Add CI validation for lockfile integrity.
- [ ] Test a clean installation against the committed revisions.

**Acceptance criteria:**

- A clean installation reproduces the committed plugin revisions.
- Plugin updates are deliberate.
- Rollback is possible.
- Startup does not unexpectedly modify the lockfile.
- The solution uses native `vim.pack`.

### 3.2. Separate plugin provisioning from normal startup

- **Status:** `[ ]`
- **Priority:** P0

**Affected areas:** `init.lua`, `lua/plugins/*.lua`, new provisioning module, plugin policy documentation, startup scripts

**Problem:** Plugin modules currently combine operations such as:

- Plugin provisioning through `vim.pack.add()`.
- Plugin module loading through `require()`.
- Feature initialization through plugin setup functions.

This makes normal startup dependent on plugin provisioning behavior. An unavailable network or incomplete installation can interfere with startup.

**Required work:**

- [ ] Establish a dedicated plugin provisioning entry point.
- [ ] Introduce an explicit bootstrap command, such as `:ConfigBootstrap`.
- [ ] Make plugin installation and updates deliberate operations.
- [ ] Move provisioning side effects out of normal startup where practical.
- [ ] Make startup verify required plugin availability.
- [ ] Provide actionable errors for missing required plugins.
- [ ] Define behavior for unavailable optional plugins.
- [ ] Preserve deterministic plugin initialization order.
- [ ] Keep provisioning, activation, and feature configuration logically separate.
- [ ] Avoid introducing another plugin manager or unnecessary lifecycle framework.

**Offline validation:**

- [ ] Verify that Neovim starts without network access when plugins are installed.
- [ ] Verify that missing plugins produce an immediate, actionable error.
- [ ] Verify that startup does not hang while attempting installation.
- [ ] Verify that normal startup does not change the plugin lockfile.

**Acceptance criteria:**

- Normal startup does not provision missing plugins.
- Plugin provisioning is independent of feature initialization.
- Existing installations start offline.
- Missing dependencies produce useful diagnostics.
- Eager plugin activation remains supported.

### 3.3. Correct DAP initialization ownership

- **Status:** `[ ]`
- **Priority:** P0

**Affected files:** `init.lua`, `lua/config/dap/setup.lua`, `lua/langs/c/c.lua`, `lua/langs/c/dap.lua`, `lua/langs/cpp/dap.lua`, `lua/langs/lua/dap.lua`, `lua/langs/init.lua`

**Confirmed problems:**

- DAP setup is invoked more than once in `init.lua`.
- Shared DAP setup directly loads language-specific debugging modules.
- The C language pack independently initializes its DAP configuration.
- Language-specific DAP configuration can execute outside the language-pack activation lifecycle.

**Required work:**

- [ ] Establish one authoritative DAP infrastructure initialization entry point.
- [ ] Remove duplicate shared DAP setup calls.
- [ ] Separate shared DAP infrastructure from language-specific configuration.
- [ ] Make language-specific DAP setup part of language-pack activation.
- [ ] Prevent disabled language packs from registering DAP integrations.
- [ ] Prevent repeated adapter registration.
- [ ] Prevent repeated launch configuration registration.
- [ ] Prevent duplicate listener and autocmd registration.
- [ ] Preserve existing debugging capabilities.

**Acceptance criteria:**

- Shared DAP infrastructure initializes once.
- Each enabled language registers its own debugging integration.
- Disabled language packs do not register debugging integrations.
- Adapters and configurations are registered exactly once.
- Existing debugging workflows remain functional.

### 3.4. Correct session configuration and documented behavior

- **Status:** `[ ]`
- **Priority:** P0

**Affected files:** `lua/plugins/mini-sessions.lua`, `scripts/smoke-tests/smoke.lua`, `docs/architecture/architecture.md`, `docs/architecture/roadmap.md`, `docs/architecture/keymaps.md`

**Confirmed problem:** The current implementation sets `autoread = false, autowrite = true`. The documented policy and smoke-test expectations state that automatic session reading and writing are disabled.

**Required work:**

- [ ] Set `autowrite = false`.
- [ ] Preserve `autoread = false`.
- [ ] Preserve explicit session save, restore, and delete operations.
- [ ] Verify that exiting Neovim does not automatically write sessions.
- [ ] Ensure session tests match the documented behavior.
- [ ] Reconcile all session-related documentation.

**Acceptance criteria:**

- Automatic session reads and writes are disabled.
- Explicit session operations work.
- Tests and documentation agree with the implementation.

### 3.5. Resolve actual keymap collisions

- **Status:** `[ ]`
- **Priority:** P0

**Affected files:** `lua/config/keymaps.lua`, `lua/plugins/fzf-lua.lua`, `lua/plugins/project.lua`, `lua/plugins/powershell.lua`, `docs/architecture/keymaps.md`

**Confirmed collisions:**

| Mapping | First owner | Conflicting owner |
|---|---|---|
| `<leader>pr` | fzf-lua resume | Project navigation |
| `<leader>ps` | PowerShell terminal | Project selection |

The project mappings are registered after the other integrations and can overwrite their behavior. The `<leader>pr` project mapping also conflicts with an explicit keymap architecture decision.

**Required work:**

- [ ] Assign unique mappings to fzf-lua, project navigation, and PowerShell.
- [ ] Preserve fzf-lua resume functionality.
- [ ] Preserve project navigation.
- [ ] Preserve PowerShell terminal access.
- [ ] Audit every plugin-owned mapping for collisions.
- [ ] Document mapping ownership.
- [ ] Add automated duplicate mapping detection.
- [ ] Report conflicting owners and mapping definitions in test failures.

**Acceptance criteria:**

- No unintended duplicate `(mode, lhs)` mappings exist.
- Each workflow has a clearly defined owner.
- Keymap documentation matches registered mappings.
- Keymap conflict checks run in CI.

### 3.6. Correct disabled-plugin keymap references

- **Status:** `[ ]`
- **Priority:** P0

**Affected files:** `init.lua`, `lua/config/keymaps.lua`, `lua/plugins/bufferline.lua`, `lua/plugins/noice.lua`

**Confirmed problem:** Bufferline and Noice initialization are commented out in the startup sequence, but their mappings remain registered. These mappings can invoke commands provided by plugins that are not initialized.

**Required work:**

- [ ] Decide whether Bufferline should be enabled or remain disabled.
- [ ] Decide whether Noice should be enabled or remain disabled.
- [ ] Remove unused mappings for disabled integrations.
- [ ] Alternatively, register mappings conditionally when their integrations are available.
- [ ] Audit other mappings that reference disabled plugins.
- [ ] Add tests for unavailable plugin commands.

**Acceptance criteria:**

- No active mapping invokes an unavailable plugin command.
- Enabled integrations have working mappings.
- Disabled integrations do not leave broken keymaps.

### 3.7. Secure Windows bootstrap distribution

- **Status:** `[ ]`
- **Priority:** P0

**Affected areas:** `scripts/windows/`, `README.md`, `docs/platforms/windows/installation.md`, release configuration, `SECURITY.md`

**Problem:** The installation process retrieves scripts from the mutable `main` branch through the GitHub API. This does not provide a sufficiently controlled distribution and integrity-verification process.

**Required work:**

- [ ] Stop executing bootstrap scripts from mutable branches.
- [ ] Publish installation scripts through tagged releases.
- [ ] Pin installation instructions to a release tag or commit SHA.
- [ ] Publish SHA-256 hashes for distributed scripts.
- [ ] Verify script hashes before execution.
- [ ] Audit remote content execution and `Invoke-Expression`.
- [ ] Minimize `-ExecutionPolicy Bypass` scope.
- [ ] Verify path handling for directories containing spaces.
- [ ] Review `$ErrorActionPreference`.
- [ ] Review `try/catch` and rollback behavior.
- [ ] Review `Set-StrictMode`.
- [ ] Document all filesystem, environment, and `PATH` modifications.
- [ ] Add PowerShell syntax validation to CI.
- [ ] Create `SECURITY.md`.
- [ ] Establish a tagged release process.

**Acceptance criteria:**

- Bootstrap scripts are distributed from immutable releases.
- Integrity is verified before execution.
- Installation behavior is documented.
- Security checks run automatically where practical.

### 3.8. Fix documentation link integrity

- **Status:** `[ ]`
- **Priority:** P0

**Affected areas:** `README.md`, `CONTRIBUTING.md`, `docs/**/*.md`, other Markdown files

**Known issues to investigate:**

- External Tools links reference incorrect paths.
- Contribution documentation references inconsistent filename casing.
- Some plugin architecture references use obsolete locations.
- Internal links and section anchors need comprehensive validation.

**Required work:**

- [ ] Audit every internal Markdown link.
- [ ] Correct incorrect file paths.
- [ ] Correct filename casing.
- [ ] Validate section anchors.
- [ ] Replace obsolete plugin documentation references with the current locations.
- [ ] Use `docs/plugins/plugin-policy.md` for plugin policy.
- [ ] Use `docs/plugins/plugin-inventory.md` for the plugin inventory.
- [ ] Use the actual Windows platform documentation paths.
- [ ] Add a Markdown link checker to CI.
- [ ] Review links in `docs/decisions/TODO.md` whenever files move.

**Acceptance criteria:**

- All internal links resolve.
- Filename casing works on case-sensitive filesystems.
- Internal section anchors resolve.
- CI enforces internal link integrity.

## 4. P1 — Runtime integration and testing reliability

### 4.1. Correct smoke-test expectations

- **Status:** `[ ]`
- **Priority:** P1

**Affected files:** `scripts/smoke-tests/smoke.lua`, `scripts/smoke-tests/smoke-javascript.lua`, related configuration modules

**Confirmed issues:**

- Session auto-write expectations contradict the current implementation.
- Windows shell validation compares the configured shell with `$ComSpec`, which normally identifies `cmd.exe`, despite the PowerShell preference.

**Required work:**

- [ ] Validate every smoke-test assertion against actual configuration.
- [ ] Correct Windows shell detection.
- [ ] Validate the selected PowerShell executable.
- [ ] Validate Windows PowerShell fallback behavior.
- [ ] Correct session behavior assertions.
- [ ] Validate platform-specific configuration independently.
- [ ] Remove assumptions that are not supported by the implementation.
- [ ] Preserve existing supported workflows.

**Acceptance criteria:**

- Smoke tests reflect actual configuration policy.
- Windows shell tests validate PowerShell rather than assuming `$ComSpec`.
- Session tests verify explicit and automatic behavior correctly.
- Supported platform checks pass.

### 4.2. Correct the JavaScript test interface

- **Status:** `[ ]`
- **Priority:** P1

**Affected file:** `lua/langs/javascript.lua`, related JavaScript tests

**Confirmed problem:** The JavaScript language module exposes `M._test.build_command`, however the corresponding implementation was not found during the repository inspection.

**Required work:**

- [ ] Verify the current JavaScript command-building implementation.
- [ ] Define the actual internal function if required.
- [ ] Expose the implementation through the test interface.
- [ ] Otherwise remove the invalid test export.
- [ ] Ensure tests exercise production command-building behavior.
- [ ] Cover valid and invalid command inputs.
- [ ] Cover unexpected and missing values.

**Acceptance criteria:**

- No undefined test exports remain.
- Production and test behavior use the same implementation.
- JavaScript command construction has regression coverage.

### 4.3. Correct Neotest adapter failure isolation

- **Status:** `[ ]`
- **Priority:** P1

**Affected files:** `lua/plugins/neotest/adapters.lua`, `lua/plugins/neotest/init.lua`, `docs/plugins/testing/neotest-configuration.md`

**Confirmed problem:** The adapter loader currently propagates an adapter loading or initialization failure in a way that can prevent unrelated adapters from being initialized. This conflicts with the documented requirement that optional adapter failures must not disable unrelated testing integrations.

**Required work:**

- [ ] Isolate adapter loading failures.
- [ ] Isolate adapter initialization failures.
- [ ] Preserve successfully initialized adapters.
- [ ] Report adapter-specific error context.
- [ ] Validate adapter return values.
- [ ] Define behavior when no adapters are available.
- [ ] Add tests where one adapter fails and another succeeds.
- [ ] Verify that disabled language packs do not activate their adapters.
- [ ] Preserve the established Neotest configuration unless a demonstrated defect requires a change.

**Acceptance criteria:**

- A failing optional adapter does not disable unrelated adapters.
- Successfully initialized adapters remain available.
- Adapter errors are actionable.
- Disabled language packs do not activate their adapters.

### 4.4. Add executable checks to language integrations

- **Status:** `[ ]`
- **Priority:** P1

**Affected files:** `lua/langs/python.lua`, `lua/langs/go.lua`, `lua/plugins/tailwind.lua`, other language-server modules

**Confirmed gaps:**

| Integration | Executable |
|---|---|
| Python | `ty`, `Python`, `ruff` |
| Go | `gopls` |
| Tailwind CSS | `tailwindcss-language-server` |

Other integrations already perform executable availability checks. The behavior should be consistent.

**Required work:**

- [ ] Verify executable availability before enabling each language server.
- [ ] Use a consistent executable-checking approach.
- [ ] Provide actionable warnings for missing optional tools.
- [ ] Do not install tools during Neovim startup.
- [ ] Keep unrelated language functionality available when one tool is missing.
- [ ] Test missing executable behavior.
- [ ] Review all language-server declarations for the same issue.

**Acceptance criteria:**

- Missing executables do not cause unnecessary startup failures.
- Available language integrations continue working.
- Missing dependencies produce clear diagnostics.

### 4.5. Correct PowerShell platform initialization

- **Status:** `[ ]`
- **Priority:** P1

**Affected files:** `init.lua`, `lua/plugins/powershell.lua`, `lua/langs/powershell.lua`, `docs/languages/powershell/support.md`

**Confirmed concern:** PowerShell plugin initialization is unconditional, while its configuration contains Windows-specific executable and PSES paths.

**Required work:**

- [ ] Define supported PowerShell integration platforms.
- [ ] Guard Windows-only configuration where appropriate.
- [ ] Resolve the PowerShell executable dynamically when cross-platform support is intended.
- [ ] Resolve and validate the PSES bundle.
- [ ] Handle missing executables and bundles gracefully.
- [ ] Keep terminal mappings consistent with platform availability.
- [ ] Ensure Linux and macOS startup are unaffected.

**Acceptance criteria:**

- PowerShell integration initializes only when its requirements are satisfied.
- Windows defaults remain supported.
- Missing optional dependencies do not break unrelated startup.
- Platform support is documented accurately.

### 4.6. Consolidate duplicate plugin dependencies

- **Status:** `[ ]`
- **Priority:** P1

**Affected files:** `lua/plugins/dap.lua`, `lua/plugins/neotest/init.lua`, `lua/plugins/chezmoi.lua`, `lua/plugins/harpoon.lua`, `lua/plugins/codecompanion.lua`, `lua/plugins/plenary.lua`

**Confirmed concern:** Shared plugin dependencies are declared in multiple modules. Examples include `nvim-nio` and `plenary.nvim`.

**Required work:**

- [ ] Establish one authoritative owner for each shared dependency.
- [ ] Remove duplicate provisioning specifications.
- [ ] Keep dependency activation separate from feature configuration.
- [ ] Ensure all dependent integrations can access shared plugins.
- [ ] Validate plugin names and version policies.
- [ ] Test clean provisioning after consolidation.

**Acceptance criteria:**

- Shared dependencies have one provisioning owner.
- No unnecessary duplicate plugin declarations remain.
- Dependent integrations continue working.

### 4.7. Consolidate CodeCompanion configuration

- **Status:** `[ ]`
- **Priority:** P1

**Affected files:** `lua/plugins/codecompanion.lua`, `lua/plugins/plenary.lua`, `init.lua`

**Confirmed concern:** Multiple CodeCompanion provisioning definitions exist, including different version constraints. The separate Plenary module is not part of the current startup sequence.

**Required work:**

- [ ] Establish one authoritative CodeCompanion configuration.
- [ ] Remove or consolidate unused provisioning definitions after checking references.
- [ ] Establish one version policy.
- [ ] Keep shared dependency ownership explicit.
- [ ] Validate the configured adapter API against the selected plugin version.
- [ ] Verify the intended local model endpoint and model configuration.
- [ ] Test CodeCompanion startup and request execution.

**Acceptance criteria:**

- One authoritative CodeCompanion configuration exists.
- Version constraints are consistent.
- The selected local adapter works.
- Unused provisioning definitions are removed.

### 4.8. Add behavioral integration tests

- **Status:** `[ ]`
- **Priority:** P1

**Required coverage:**

| Integration | Required validation |
|---|---|
| LSP | Client attachment using a controlled test server |
| Formatting | Formatter resolution and format-on-save policy |
| DAP | Adapter registration exactly once |
| Neotest | Adapter discovery, execution, and failure isolation |
| Keymaps | Mapping registration and collision detection |
| Plugins | Initialization order and error reporting |
| Language registry | Metadata validation and disabled-pack isolation |
| Sessions | Explicit save, restore, delete, and no automatic writes |
| External tools | Missing executable and invalid configuration behavior |
| Platform support | Windows, Linux, and macOS behavior where supported |

**Acceptance criteria:**

- Tests validate actual behavior, not only module loading.
- Negative paths are covered.
- Regressions can be detected automatically.

## 5. P1 — CI and automated repository validation

### 5.1. Introduce GitHub Actions

- **Status:** `[ ]`
- **Priority:** P1

**Required location:** `.github/workflows/ci.yml`

**Required validation:**

- [ ] Lua syntax checks.
- [ ] StyLua formatting checks.
- [ ] Existing Lua unit tests.
- [ ] Smoke tests.
- [ ] CMake tests where applicable.
- [ ] Rust tests where applicable.
- [ ] Markdown linting.
- [ ] Markdown link validation.
- [ ] PowerShell syntax checks.
- [ ] Plugin lockfile integrity.
- [ ] Fresh-install validation.
- [ ] Startup smoke tests.
- [ ] Keymap-conflict detection.
- [ ] Language registry validation.

**Platform matrix:**

- [ ] Ubuntu.
- [ ] Windows.
- [ ] macOS if officially supported.

**Neovim matrix:**

- [ ] Minimum supported version: `0.12.0`.
- [ ] Latest stable release.
- [ ] Nightly as a non-blocking compatibility check.

**Acceptance criteria:**

- CI runs on every pull request and push.
- Supported platform checks are explicit.
- Required checks block merging when they fail.
- CI does not depend on undocumented local state.

### 5.2. Validate clean installation

- **Status:** `[ ]`
- **Priority:** P1

**Required work:**

- [ ] Start from an empty plugin data directory.
- [ ] Bootstrap from the committed lockfile.
- [ ] Verify that all required plugins are installed.
- [ ] Verify that the lockfile remains unchanged.
- [ ] Run smoke tests against the installed plugin set.
- [ ] Test offline startup after provisioning.
- [ ] Test missing-plugin behavior.

**Acceptance criteria:**

- Fresh installation is reproducible.
- Startup is independent of network access after provisioning.
- Missing dependencies are reported clearly.

### 5.3. Add standard development commands

- **Status:** `[ ]`
- **Priority:** P1

**Potential files:** `Makefile`, `justfile`, `docs/development/testing.md`, `scripts/README.md`

**Required work:**

- [ ] Provide standard test command.
- [ ] Provide lint command.
- [ ] Provide fmt command.
- [ ] Provide bootstrap command.
- [ ] Provide smoke command.
- [ ] Provide startup-bench command.
- [ ] Document local and CI execution.
- [ ] Document prerequisites.

**Acceptance criteria:**

- Contributors can run the required checks consistently.
- Local and CI commands use the same validation procedures.

## 6. P2 — Language registry and architecture

### 6.1. Improve language registry discovery

- **Status:** `[ ]`
- **Priority:** P2

**Affected files:** `lua/langs/init.lua`, `lua/config/languages.lua`, language-pack modules

**Problem:** Language discovery uses filesystem traversal and module resolution. Repeated discovery may perform unnecessary filesystem operations during one startup.

**Required work:**

- [ ] Review discovery entry points.
- [ ] Avoid repeated filesystem traversal during one startup.
- [ ] Cache discovered module names or resolved registry information where appropriate.
- [ ] Preserve deterministic discovery order.
- [ ] Preserve explicit language activation.
- [ ] Ensure disabled language packs remain inactive.
- [ ] Avoid caching mutable state unnecessarily.
- [ ] Test repeated registry access.

**Acceptance criteria:**

- Discovery is deterministic.
- Repeated access does not unnecessarily repeat filesystem traversal.
- Disabled language packs remain inactive.
- Existing language packs continue working.

### 6.2. Expand language registry validation

- **Status:** `[ ]`
- **Priority:** P2

**Required validation:**

- [ ] Required language identifiers.
- [ ] Duplicate language identifiers.
- [ ] Required metadata fields.
- [ ] Formatter list entries are non-empty strings.
- [ ] Parser declarations and dependencies.
- [ ] Executable declarations.
- [ ] Optional setup functions.
- [ ] Activation configuration types.
- [ ] Invalid language modules.
- [ ] Unknown language pack references.
- [ ] Duplicate metadata ownership.

Validation must not activate language packs merely to inspect their metadata.

**Acceptance criteria:**

- Invalid entries are rejected with useful errors.
- Duplicate registrations are detected.
- Registry validation is independent of language activation.

### 6.3. Clarify plugin lifecycle responsibilities

- **Status:** `[ ]`
- **Priority:** P2

**Affected files:** `lua/plugins/*.lua`, `docs/plugins/plugin-policy.md`, `docs/plugins/plugin-inventory.md`

**Required work:**

- [ ] Define provisioning ownership.
- [ ] Define plugin activation ownership.
- [ ] Define feature configuration ownership.
- [ ] Document whether these responsibilities are separate modules or logically separate operations.
- [ ] Preserve deterministic initialization order.
- [ ] Ensure installation does not imply every plugin feature is enabled.
- [ ] Avoid unnecessary lifecycle abstractions.

**Acceptance criteria:**

- Plugin lifecycle responsibilities are explicit.
- Documentation reflects implementation.
- Plugin initialization remains predictable.

### 6.4. Improve initialization organization

- **Status:** `[ ]`
- **Priority:** P2

**Affected files:** `init.lua`, potentially `lua/plugins/init.lua`, configuration initialization modules

**Required work:**

- [ ] Review the complete startup sequence.
- [ ] Group initialization responsibilities logically.
- [ ] Preserve explicit ordering.
- [ ] Evaluate a focused plugin initialization coordinator.
- [ ] Keep platform, editor, language, and plugin responsibilities distinct.
- [ ] Avoid duplicate initialization.
- [ ] Preserve visible initialization failures.

**Acceptance criteria:**

- Startup sequence is easy to inspect.
- Initialization order is deterministic.
- No unnecessary abstraction layers are introduced.

### 6.5. Improve initialization error context

- **Status:** `[ ]`
- **Priority:** P2

**Affected areas:** `init.lua`, plugin initialization modules, language initialization modules, configuration modules

**Required work:**

- [ ] Review current error propagation.
- [ ] Add module-specific context where it materially improves diagnostics.
- [ ] Preserve original errors and tracebacks.
- [ ] Keep critical initialization failures visible.
- [ ] Avoid silently swallowing failures through `pcall`.
- [ ] Use protected calls only for explicitly recoverable or optional behavior.
- [ ] Avoid creating duplicate module-loading utilities.

**Acceptance criteria:**

- Failed modules are identified clearly.
- Original tracebacks are preserved.
- Critical failures remain visible.
- Optional failures have explicit recovery policies.

### 6.6. Extract Windows shell configuration

- **Status:** `[ ]`
- **Priority:** P2

**Affected files:** `lua/config/options.lua`, new `lua/config/shell.lua`, `init.lua`

**Required work:**

- [ ] Move Windows shell detection into `lua/config/shell.lua`.
- [ ] Preserve PowerShell 7 preference.
- [ ] Preserve Windows PowerShell fallback.
- [ ] Preserve encoding and shell execution behavior.
- [ ] Keep general editor options in `lua/config/options.lua`.
- [ ] Ensure shell initialization occurs once.
- [ ] Verify Linux and macOS behavior remains unchanged.

**Acceptance criteria:**

- Platform-specific shell configuration has a clear owner.
- Existing Windows behavior is preserved.
- Cross-platform startup remains functional.

### 6.7. Resolve statusline ownership

- **Status:** `[ ]`
- **Priority:** P2

**Affected files:** `lua/config/options.lua`, `lua/plugins/lualine.lua`, `scripts/smoke-tests/smoke.lua`

**Problem:** The native statusline is configured in the options module, while Lualine also configures the statusline. The intended ownership and fallback behavior need to be explicit.

**Required work:**

- [ ] Decide whether Lualine owns the active statusline.
- [ ] Decide whether the native statusline is an intentional fallback.
- [ ] Reconcile `laststatus = 3` with Lualine's `globalstatus` setting.
- [ ] Remove redundant configuration or document the fallback.
- [ ] Add a statusline behavior test.

**Acceptance criteria:**

- Exactly one intended statusline owner is active.
- Fallback behavior is explicit.
- Documentation and tests agree.

### 6.8. Resolve default language-pack policy

- **Status:** `[ ]`
- **Priority:** P2

**Affected files:** `lua/config/languages.lua`, `README.md`, language architecture documentation

**Problem:** The README describes a minimal installation, while the default language configuration enables a broad set of language packs.

**Decision required:** Choose one:

- Keep the broad default and document its rationale.
- Reduce the default-enabled set and make additional packs opt-in.

**Required work:**

- [ ] Document the default-enabled language packs.
- [ ] Establish the intended default surface.
- [ ] Reconcile README claims.
- [ ] Add a test verifying the documented default set.

**Acceptance criteria:**

- Default behavior is explicit.
- README and configuration agree.
- Tests detect unintended default changes.

## 7. P2 — Reproducibility, performance, and compatibility

### 7.1. Establish startup performance measurements

- **Status:** `[ ]`
- **Priority:** P2

**Affected areas:** `init.lua`, `scripts/`, performance documentation, CI

**Required work:**

- [ ] Add a startup benchmark using Neovim's `--startuptime`.
- [ ] Measure cold startup.
- [ ] Measure subsequent startup.
- [ ] Record a baseline.
- [ ] Identify expensive initialization modules.
- [ ] Define a reasonable startup performance budget.
- [ ] Track regressions.
- [ ] Document performance results.
- [ ] Investigate expensive operations before considering lazy loading.

**Architectural decision:** Eager loading is intentional. Do not introduce lazy loading simply to reduce the number of `require()` calls.

**Acceptance criteria:**

- Startup performance is measurable.
- A baseline is documented.
- Regressions can be detected.
- Lazy-loading decisions are evidence-based.

### 7.2. Verify Neovim minimum-version compatibility

- **Status:** `[ ]`
- **Priority:** P2

**Affected areas:** `init.lua`, `lua/`, CI configuration

**Current state:** The runtime minimum-version check already exists. Do not duplicate it.

**Required work:**

- [ ] Test the configuration on Neovim `0.12.0`.
- [ ] Test the latest stable release.
- [ ] Test nightly as an informational check.
- [ ] Review APIs that may require a version newer than `0.12.0`.
- [ ] Gate newer APIs where appropriate.
- [ ] Document actual compatibility limitations.

**Acceptance criteria:**

- The documented minimum version is tested.
- Unsupported APIs do not cause unexplained startup failures.
- Compatibility claims match CI results.

### 7.3. Audit module-level globals

- **Status:** `[ ]`
- **Priority:** P2

**Affected areas:** `init.lua`, `lua/config/`, `lua/langs/`, `lua/plugins/`

**Required work:**

- [ ] Audit unintended global assignments.
- [ ] Review `_G` usage.
- [ ] Check module state ownership.
- [ ] Add `local` declarations where appropriate.
- [ ] Preserve intentional global APIs.

**Acceptance criteria:**

- No unintended global assignments remain.
- Intentional global state is documented.

### 7.4. Review plugin dependency and version policies

- **Status:** `[ ]`
- **Priority:** P2

**Required work:**

- [ ] Review all `vim.pack.add()` call sites.
- [ ] Ensure consistent plugin names.
- [ ] Review version constraints.
- [ ] Review shared dependency ownership.
- [ ] Establish revision pinning rules.
- [ ] Document plugin update and rollback procedures.
- [ ] Validate clean installation.

**Acceptance criteria:**

- Plugin declarations follow one policy.
- Shared dependencies are not redundantly provisioned.
- Revision management is reproducible.

## 8. P3 — Documentation and repository maintenance

### 8.1. Establish development documentation

- **Status:** `[ ]`
- **Priority:** P3

**Potential files:** `docs/development/README.md`, `docs/development/testing.md`, `docs/development/ci.md`, `docs/development/bootstrap.md`

**Required work:**

- [ ] Create a development documentation index.
- [ ] Document local testing.
- [ ] Document CI checks.
- [ ] Document plugin provisioning.
- [ ] Document startup benchmarking.
- [ ] Document supported development environments.

### 8.2. Improve plugin inventory

- **Status:** `[ ]`
- **Priority:** P3

**Affected file:** `docs/plugins/plugin-inventory.md`

**Required work:**

- [ ] Record plugin ownership.
- [ ] Record provisioning and revision policy.
- [ ] Record activation behavior.
- [ ] Record shared dependencies.
- [ ] Distinguish loaded integrations from behaviorally verified integrations.
- [ ] Link relevant tests where available.

### 8.3. Add troubleshooting documentation

- **Status:** `[ ]`
- **Priority:** P3

**Cover:**

- Missing plugins.
- Network and bootstrap failures.
- Git availability.
- Incorrect Neovim versions.
- Missing language servers.
- Missing formatters.
- DAP adapter failures.
- Neotest adapter failures.
- PowerShell and PSES configuration.
- Platform-specific behavior.

### 8.4. Establish release documentation

- **Status:** `[ ]`
- **Priority:** P3

**Required work:**

- [ ] Add `CHANGELOG.md` if absent.
- [ ] Document release conventions.
- [ ] Document plugin revision changes.
- [ ] Document bootstrap changes.
- [ ] Document compatibility changes.
- [ ] Add release notes for distribution changes.
- [ ] Add release tags.

### 8.5. Add repository security documentation

- **Status:** `[ ]`
- **Priority:** P3

**Required file:** `SECURITY.md`

**Document:**

- Plugin revision policy.
- Bootstrap integrity verification.
- Supported versions.
- Security reporting procedure.
- Dependency update policy.

### 8.6. Review repository housekeeping

- **Status:** `[ ]`
- **Priority:** P3

**Required work:**

- [ ] Verify `.gitignore` excludes local Neovim artifacts.
- [ ] Ensure the plugin lockfile is not ignored.
- [ ] Review editor and operating-system artifacts.
- [ ] Add Dependabot or Renovate configuration for GitHub Actions.
- [ ] Do not enable uncontrolled automated plugin updates.
- [ ] Evaluate optional pre-commit hooks.
- [ ] Add `scripts/README.md`.
- [ ] Verify the existing `.editorconfig`.
- [ ] Verify the existing `LICENSE`.
- [ ] Review case-insensitive filename collisions.
- [ ] Add CI, license, and minimum Neovim version badges where appropriate.

### 8.7. Review architecture documentation

- **Status:** `[ ]`
- **Priority:** P3

**Required work:**

- [ ] Remove obsolete roadmap stage references.
- [ ] Reconcile implementation and architecture decisions.
- [ ] Document plugin provisioning boundaries.
- [ ] Document language activation ownership.
- [ ] Document DAP lifecycle ownership.
- [ ] Document keymap ownership.
- [ ] Document session policy.
- [ ] Document performance decisions.
- [ ] Keep architecture documentation focused on actual project behavior.

## 9. Optional improvements

These items should not block critical reliability work unless investigation identifies a concrete defect.

### 9.1. Evaluate a plugin initialization coordinator

**Potential file:** `lua/plugins/init.lua`

Evaluate whether a dedicated coordinator improves readability and ownership. Do not introduce it if the existing startup structure is already sufficiently clear.

### 9.2. Evaluate further negative-path testing

Consider:

- Missing dependencies.
- Invalid configuration values.
- Disabled language packs.
- Missing executables.
- Failed plugin initialization.
- Invalid language registry entries.
- Duplicate initialization.
- Missing external tools.
- Invalid command output.
- Unsupported platform behavior.

### 9.3. Evaluate additional startup optimization

Do not introduce lazy loading or caching without measurements demonstrating a meaningful benefit.

## 10. Findings explicitly excluded from remediation

The following findings must not be treated as outstanding defects without new evidence.

### 10.1. Empty keymap allegation

**Status:** Resolved as a false positive.

The current keymap implementation contains valid mappings, including:

```lua
map("n", "<C-h>", "<C-w>h", { desc = "Focus left window", })
map("n", "<C-j>", "<C-w>j", { desc = "Focus lower window", })
map("n", "<C-Up>", "<cmd>resize -2<CR>", { desc = "Decrease window height", })
map({ "n", "i", "v" }, "<C-s>", "<cmd>write<CR>", { desc = "Save file", })
```

**Decision:** No empty-LHS correction is required.

### 10.2. Autocmd API consistency

The coexistence of `vim.hl.on_yank()` and `vim.api.nvim_create_autocmd()` is valid.

**Decision:** Do not change these APIs merely to make their usage uniform.

### 10.3. Global `config_root`

The current `init.lua` already declares `config_root` as a local variable.

**Decision:** No correction is required for this specific finding. Continue the broader global audit.

### 10.4. Neovim minimum-version check

The runtime version check already exists.

**Decision:** Do not duplicate it. Validate compatibility through tests.

### 10.5. Native-first architecture

Preserve native Neovim capabilities where they satisfy requirements. Do not introduce third-party frameworks without a demonstrated technical need.

### 10.6. Native plugin management

Keep `vim.pack`. Do not introduce another plugin manager.

### 10.7. Eager loading

Preserve the existing eager-loading policy unless performance measurements justify a change.

### 10.8. Neotest configuration

Preserve the established Neotest implementation. Only modify it to correct verified defects, such as adapter failure isolation or duplicate initialization.

### 10.9. Language-pack architecture

Preserve the existing language registry and language-pack model. Improve lifecycle ownership, discovery, validation, and testing without replacing the architecture unnecessarily.

## 11. Project-specific configuration decisions

These decisions must be verified against the currently approved HETFS configuration before changing implementation.

### 11.1. CodeCompanion local model

The repository currently contains an Ollama adapter configuration using `qwen2.5-coder:7b`.

The previously selected configuration used:

| Field | Value |
|---|---|
| Endpoint | `localhost:8000` |
| Model | `sweep` |

**Required work:**

- [ ] Confirm the authoritative local model endpoint.
- [ ] Confirm the intended model.
- [ ] Reconcile the repository implementation.
- [ ] Test a real local request.
- [ ] Document the required local service.

Do not assume that an earlier configuration remains authoritative without verification.

### 11.2. Platform support

- [ ] Confirm whether Windows, Linux, and macOS are all officially supported.
- [ ] Reconcile installation instructions with actual platform support.
- [ ] Ensure CI reflects the supported platforms.
- [ ] Avoid claiming support for untested environments.

## 12. Implementation sequence

Complete each milestone independently. Do not begin the next milestone until the current milestone satisfies its acceptance criteria.

| Milestone | Scope | Priority |
|---|---|---|
| 1 | DAP lifecycle and language activation ownership | P0 |
| 2 | Session behavior, keymap collisions, and orphaned mappings | P0 |
| 3 | Plugin provisioning separation and reproducibility | P0 |
| 4 | Windows bootstrap security | P0 |
| 5 | Smoke-test correctness and JavaScript test interface | P1 |
| 6 | Neotest adapter isolation and plugin dependency ownership | P1 |
| 7 | Executable checks and PowerShell platform initialization | P1 |
| 8 | Behavioral integration tests and CI | P1 |
| 9 | Language registry validation and discovery | P2 |
| 10 | Initialization organization and platform separation | P2 |
| 11 | Startup performance and compatibility validation | P2 |
| 12 | Documentation integrity and release readiness | P3 |

### 12.1. Milestone completion protocol

For every milestone:

1. Inspect the current implementation and related dependencies.
2. Confirm the findings against the current branch.
3. Identify the smallest correct implementation.
4. Update implementation and tests together.
5. Run syntax and formatting checks.
6. Run relevant unit and integration tests.
7. Validate negative paths.
8. Review all changed files.
9. Update documentation where necessary.
10. Record completed work in this TODO.
11. Report any remaining limitations.

Do not bundle unrelated refactoring into a milestone.

## 13. Engineering rules

These rules apply to all remediation work.

1. Inspect the repository before changing files.
2. Review dependencies and related modules before modifying architecture.
3. Preserve existing functionality unless a change is explicitly required.
4. Avoid unrelated refactoring.
5. Do not introduce dependencies without technical justification.
6. Prefer native Neovim capabilities.
7. Preserve `vim.pack`.
8. Preserve the language-pack architecture.
9. Preserve deterministic initialization.
10. Avoid duplicate setup and registration.
11. Keep critical failures visible.
12. Test failure paths, not only successful execution.
13. Do not install external tools during normal startup.
14. Validate supported platforms and Neovim versions.
15. Run relevant tests before completing a milestone.
16. Review complete changed files for consistency.
17. Update architecture documentation when decisions change.
18. Report findings that cannot be verified instead of treating them as confirmed defects.
19. Do not modify established Neotest behavior without a demonstrated defect.
20. Do not introduce lazy loading without performance evidence.

## 14. Distribution-ready definition of done

The configuration is ready for broad distribution when all applicable requirements are satisfied.

### 14.1. Reproducibility

- [ ] A committed plugin lockfile exists.
- [ ] Clean installation reproduces committed revisions.
- [ ] Plugin updates and rollback procedures are documented.
- [ ] Startup does not unexpectedly modify plugin revisions.

### 14.2. Reliability

- [ ] Normal startup is independent of network access.
- [ ] Missing plugins produce actionable errors.
- [ ] DAP initializes once.
- [ ] Language-specific integrations respect activation.
- [ ] Session behavior matches documented policy.
- [ ] No unintended keymap collisions exist.
- [ ] Disabled plugins do not leave broken mappings.
- [ ] Neotest adapter failures are isolated.

### 14.3. Security

- [ ] Windows bootstrap uses tagged releases.
- [ ] Bootstrap integrity is verified.
- [ ] `SECURITY.md` exists.
- [ ] Installation side effects are documented.

### 14.4. Testing and CI

- [ ] Lua syntax and formatting checks pass.
- [ ] Unit tests pass.
- [ ] Smoke tests pass.
- [ ] Behavioral integration tests cover critical integrations.
- [ ] Keymap-conflict checks run in CI.
- [ ] Supported operating systems are validated.
- [ ] Minimum Neovim version is tested.
- [ ] Fresh-install validation passes.
- [ ] Offline-startup validation passes.

### 14.5. Architecture

- [ ] Plugin lifecycle responsibilities are explicit.
- [ ] Language registry behavior is deterministic.
- [ ] Initialization ownership is clear.
- [ ] Platform-specific behavior is isolated appropriately.
- [ ] Startup performance has a documented baseline.

### 14.6. Documentation and release

- [ ] Internal documentation links resolve.
- [ ] Architecture documentation matches implementation.
- [ ] Default language-pack behavior is documented.
- [ ] Installation instructions are accurate.
- [ ] Release process is documented.
- [ ] A tagged release exists.

A release must not be described as distribution-ready while any applicable critical requirement remains incomplete.

## 15. Authoritative project references

### 15.1. Repository

- `https://github.com/hetfs/nvim-config`

### 15.2. Architecture and implementation

- `init.lua`
- `lua/config/`
- `lua/langs/`
- `lua/plugins/`
- `scripts/`

### 15.3. Documentation

- `docs/architecture/`
- `docs/plugins/plugin-policy.md`
- `docs/plugins/plugin-inventory.md`
- `docs/decisions/TODO.md`
- `docs/platforms/`
- `docs/languages/`

### 15.4. Project policies

- Native-first Neovim configuration.
- Native `vim.pack` plugin management.
- Eager loading unless measured performance justifies a change.
- Explicit language-pack activation.
- Deterministic initialization.
- Reproducible plugin revisions.
- Cross-platform behavior based on verified support.
- Test before proceeding to the next milestone.

---

**Document ownership:** `docs/decisions/TODO.md`

**Maintenance rule:** Update this document as remediation work progresses. Do not create separate competing fix lists. New findings must be verified and incorporated here, and completed items must retain enough context to explain what was changed and how it was validated.
