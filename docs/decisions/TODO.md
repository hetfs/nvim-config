# TODO

> Remediation and hardening plan for `hetfs/nvim-config`.
>
> This file tracks work required to back the project's claims of
> **reproducibility**, **reliability**, **security**, and **documentation
> accuracy**. Items are grouped by priority and ordered so that earlier
> items unblock later ones.
>
> **Status legend**
>
> - `[ ]` open
> - `[~]` in progress
> - `[x]` done
> - `[!]` blocked — add a note explaining why
>
> **Priority legend**
>
> - **P0** — blocking for distribution; must land before a public release
> - **P1** — important reliability / security; should land before broad sharing
> - **P2** — quality and coverage; land in the next maintenance window
> - **P3** — polish and housekeeping; land opportunistically
>
> **Definition of done** for “distribution-ready” is at the bottom of this
> file. A change is only considered complete when the relevant DoD bullet
> is satisfied and CI is green.

---

## At a glance

| Priority | Theme                                   | Items | Blocks distribution |
| -------- | --------------------------------------- | ----- | ------------------- |
| **P0**   | Reproducibility (lockfile + pinning)   | 5     | yes                 |
| **P0**   | Startup / provisioning separation       | 5     | yes                 |
| **P0**   | Windows bootstrap security              | 6     | yes                 |
| **P0**   | Documentation link integrity            | 5     | yes                 |
| **P1**   | CI enforcement                          | 11    | yes (as a set)      |
| **P1**   | Behavioral test coverage                | 8     | no                  |
| **P1**   | Keymap-conflict / ownership enforcement | 4     | no                  |
| **P2**   | Code-quality fixes                      | 6     | no                  |
| **P2**   | Minimum-version compatibility           | 5     | no                  |
| **P2**   | Default language surface                | 3     | no                  |
| **P3**   | Documentation polish                    | 10    | no                  |
| **P3**   | Housekeeping                            | 6     | no                  |

---

## P0 — Reproducibility *(blocking)*

The README claims a “reproducible setup”. Today, plugin declarations call
`vim.pack.add()` without `version`/`rev` and the repository does not commit
`nvim-pack-lock.json`. Two installs on different days can resolve different
plugin code.

- [ ] **Commit `nvim-pack-lock.json`** at the repository root.
  - _Acceptance:_ the file exists in `main`, is not gitignored, and a fresh
    install on the minimum Neovim version does not modify it.

- [ ] **Document the lockfile workflow** in `README.md` and
      `docs/architecture/plugins.md`.
  - How the lockfile is generated on first install.
  - How to update it deliberately (`:lua vim.pack.update()` + commit).
  - That users must not delete it and that CI verifies it.

- [ ] **Pin unstable plugins by revision.**
  - Add `version` or `rev` to `vim.pack.add()` entries for plugins with
    fast-moving APIs (`snacks.nvim`, `lualine.nvim`, LSP-related plugins,
    DAP plugins).
  - Leave stable, low-churn plugins on the default branch; the lockfile
    covers them.
  - _Acceptance:_ `docs/architecture/plugins.md` inventory records
    pinned / default-branch per plugin.

- [ ] **Add a CI check that a clean install reproduces the lockfile.**
  - Fail the build if `git diff nvim-pack-lock.json` is non-empty after a
    fresh install on the minimum supported Neovim version.

- [ ] **Add a CI check that startup does not mutate the lockfile** at
      runtime (regression guard for implicit installs; see next section).

---

## P0 — Startup / provisioning separation *(blocking)*

`init.lua` eagerly requires roughly fifty plugin modules, and each module
calls `vim.pack.add()` at module-load time. Startup is therefore also a
plugin-installation step: a slow or unreachable network can abort or
partially complete it.

- [ ] **Decouple plugin installation from normal startup.**
  - [ ] Introduce a bootstrap command (e.g. `:ConfigBootstrap`) that
        installs or updates plugins from the lockfile.
  - [ ] Make `init.lua` detect missing plugins and fail with a clear,
        actionable message pointing at the bootstrap command.
  - [ ] Remove `vim.pack.add()` side-effects from module-load paths where
        possible; move them into the bootstrap path or a guarded
        provisioning module.

- [ ] **Verify offline startup.**
  - [ ] Start Neovim with no network and confirm startup succeeds when
        plugins are already installed.
  - [ ] Start Neovim with no network and confirm startup **fails loudly**
        (does not hang) when plugins are missing.
  - [ ] Encode both cases as CI jobs.

- [ ] **Measure and document startup time.**
  - [ ] Add a startup benchmark script (`--startuptime` capture) under
        `scripts/`.
  - [ ] Record the baseline in `docs/architecture/performance.md`.
  - [ ] Re-evaluate whether eager loading of ~50 plugin modules can be
        reduced before Stage 16 — either pull lazy-loading forward or
        document the measured cost and rationale.

- [ ] **Update the roadmap** to reflect what moved out of Stage 16 and why.

- [ ] **Add a “Reproducibility” section to `README.md`** describing the
      lockfile contract and the bootstrap flow end to end.

---

## P0 — Windows bootstrap security *(blocking)*

The current Windows instructions download every `.ps1` from the `main`
branch via the GitHub API and immediately execute `bootstrap.ps1`, with no
pinned commit, checksum, or signature. Anyone who can push to `main` can
change what runs on a user’s machine.

- [ ] **Stop executing scripts from the mutable `main` branch.**
  - [ ] Remove the GitHub-API-driven download-and-run instruction from
        `docs/platforms/windows/installation.md`.
  - [ ] Publish bootstrap scripts from a tagged release.
  - [ ] Pin the install command to a specific tag or commit SHA.

- [ ] **Add integrity verification.**
  - [ ] Publish SHA-256 hashes for bootstrap scripts in release notes.
  - [ ] Have the install command verify the hash before executing.
  - [ ] Document exactly what each script changes (files, directories,
        environment, PATH), with before/after directory listings.

- [ ] **Audit `bootstrap.ps1` and sibling scripts.**
  - [ ] `Invoke-Expression` / `iex` usage on remote content — remove or
        justify.
  - [ ] `-ExecutionPolicy Bypass` scope — minimize.
  - [ ] Paths containing spaces (e.g. `$env:USERPROFILE`).
  - [ ] Error handling: `$ErrorActionPreference`, `try/catch`,
        `Set-StrictMode -Version Latest`.

- [ ] **Add PowerShell syntax checks to CI** (`PSScriptAnalyzer` or
      `[System.Management.Automation.Language.Parser]::ParseFile`).

- [ ] **Add a `SECURITY.md`** describing how plugins are pinned, how
      bootstrap scripts are verified, and how to report a vulnerability.

- [ ] **Add release tags** and use them as the source for bootstrap
      scripts.

---

## P0 — Documentation link integrity *(blocking)*

Broken links disproportionately hurt a project whose documentation is a
headline feature.

- [ ] **Fix broken links in `README.md`.**
  - [ ] External Tools → `docs/platforms/windows/external-tools.md`
        (currently points at `docs/architecture/platforms/windows/...`).
  - [ ] Contributing → `CONTRIBUTING.md` (currently `Contributing.md`).

- [ ] **Normalize filename casing.**
  - [ ] Rename `Contributing.md` → `CONTRIBUTING.md` and update all
        references.

- [ ] **Audit every `docs/` link** in `README.md`, `CONTRIBUTING.md`, and
      all other markdown files for path and case correctness.

- [ ] **Add a markdown link checker to CI** (e.g. `lychee` /
      `lychee-action`, or `markdown-link-check`).
  - Fail on broken internal links.
  - Optionally warn on broken external links.

- [ ] **Verify in-repo anchors** referenced from docs resolve (section
      headings match anchors).

---

## P1 — CI enforcement

The repository already contains syntax checks, smoke tests, CMake/Rust
tests, markdownlint, and StyLua configs, but no CI workflow runs them.

- [ ] **Create `.github/workflows/ci.yml`** with a matrix over:
  - OS: `ubuntu-latest`, `windows-latest` (add `macos-latest` if
    supported is claimed).
  - Neovim: **minimum supported (0.12.0)** and **latest stable / nightly**.

- [ ] **Run on every push and pull request:**
  - [ ] Lua syntax check.
  - [ ] StyLua formatting check (`stylua --check .`).
  - [ ] Markdown lint (using the existing `.markdownlint.*` config).
  - [ ] Markdown link check (from P0).
  - [ ] PowerShell syntax check (from P0).
  - [ ] CMake tests, if present in the repo.
  - [ ] Rust tests, if present in the repo.

- [ ] **Fresh-install job.**
  - [ ] Start from an empty `stdpath("data")/site/pack`.
  - [ ] Bootstrap from the committed lockfile.
  - [ ] Assert `nvim-pack-lock.json` is unchanged.
  - [ ] Run smoke tests against the installed plugin set.

- [ ] **Startup smoke job.**
  - [ ] `nvim --headless +qa` on a clean config.
  - [ ] Assert exit code 0 and no error output.

- [ ] **Add a CI status badge** to `README.md`.

- [ ] **Document the CI matrix** in `CONTRIBUTING.md` so contributors know
      what must pass before review.

---

## P1 — Behavioral test coverage

The existing smoke tests are structural. They verify metadata, mappings,
and some failure contracts — but not that LSP attaches, formatters resolve,
or DAP configurations are selectable at runtime.

- [ ] **LSP attach test (stub server).**
  - [ ] Register a minimal in-process LSP stub that responds to
        `initialize`.
  - [ ] Assert the language pack’s client attaches for a sample filetype
        in at least two packs (one native-tooling, one external-server).
  - [ ] Assert capabilities from the stub appear as expected.

- [ ] **Formatter resolution test.**
  - [ ] For each pack with formatters declared, assert the expected
        executable name resolves.
  - [ ] Assert format-on-save is **disabled by default** (regression
        guard for the documented default).

- [ ] **DAP configuration test.**
  - [ ] Assert every declared adapter is registered **exactly once**
        (regression guard for the duplicate `setup()` call — see P2).
  - [ ] Assert at least one launch configuration per enabled language is
        selectable.

- [ ] **Keymap registration test.**
  - [ ] After plugin load, assert every documented mapping exists.
  - [ ] Assert no mapping is bound twice with conflicting behavior
        (see next section).

- [ ] **Plugin load-order test.**
  - [ ] Assert `lualine` owns `statusline` after startup (regression
        guard — see P2).
  - [ ] Assert no plugin module errors are swallowed during startup
        (capture `:messages` / `v:errmsg`).

- [ ] **Promote the plugin inventory** from “loaded” to “behaviorally
      verified” where a test exists. Update the inventory columns in
      `docs/architecture/plugins.md`.

- [ ] **Add `docs/development/testing.md`** describing how to run tests
      locally and in CI.

- [ ] **Add a `Makefile` or `justfile`** with targets: `test`, `lint`,
      `fmt`, `bootstrap`, `smoke`, `startup-bench`. Document in
      `CONTRIBUTING.md`.

---

## P1 — Keymap-conflict and ownership enforcement

`Snacks Picker` and `fzf-lua` are both loaded, and the documentation states
their mappings “must not silently overlap”. Nothing enforces that.

- [ ] **Add an automated keymap-conflict check.**
  - [ ] Script that walks all registered mappings after startup and fails
        if two modules bind the same `(mode, lhs)` with different
        handlers.
  - [ ] Wire it into CI and into the smoke tests.

- [ ] **Resolve `Snacks Picker` vs. `fzf-lua` ownership explicitly.**
  - [ ] Decide which owns which mappings; document in
        `docs/architecture/plugins.md`.
  - [ ] If both must coexist, add a regression test that each owns its
        declared subset.
  - [ ] If they overlap, remove the redundant one or gate the second
        behind an opt-in flag.

- [ ] **Audit all plugin mapping tables** for accidental overlap beyond
      the two pickers.

- [ ] **Document the mapping ownership model** in
      `docs/architecture/keymaps.md` (or the existing keymap doc).

---

## P2 — Code-quality fixes

- [ ] **Fix the unintended global in `init.lua`** — `config_root` is
      assigned without `local`. Make it `local` and pass it explicitly.

- [ ] **Remove the duplicate DAP setup call.** Keep one
      `require("config.dap.setup").setup()` at the correct point in
      startup; document why that call site is right.

- [ ] **Remove the redundant `statusline` in `options.lua`** — it is set
      there and then overwritten by `lualine`. Either delete it or
      explicitly document it as a pre-lualine fallback guarded by a
      condition.

- [ ] **Audit all module-level globals** across `lua/` — grep for
      assignments without `local` and for `_G.` usage. Fix any unintended
      ones.

- [ ] **Review `vim.pack.add()` call sites** to ensure every plugin has a
      `name` and, where appropriate, a `version`/`rev` (ties into P0
      pinning).

- [ ] **Extend language-registry validation tests.**
  - [ ] Formatter list entries are strings and non-empty.
  - [ ] Activation booleans reject non-boolean values (already
        implemented — add a test).
  - [ ] Newly added packs satisfy the metadata shape.

---

## P2 — Minimum-version compatibility

`vim.pack` and the modern LSP APIs set a high floor (Neovim 0.12.0). That
is a deliberate choice; it should be tested explicitly.

- [ ] **Add a CI job pinned to Neovim 0.12.0** (the documented minimum).

- [ ] **Add a CI job on Neovim nightly** to catch upcoming breakages
      early — non-blocking, informational.

- [ ] **Document any APIs requiring > 0.12.0** and gate them behind
      version checks where present.

- [ ] **Add a runtime version check** in `init.lua` that fails with a
      clear message if Neovim < 0.12.0, if not already present.

- [ ] **Add a startup test on the minimum version** (part of the CI
      matrix above).

---

## P2 — Default language surface

The README describes a “minimal installation”, but the default language
configuration enables nearly every pack. One of the two should change.

- [ ] **Document which language packs are enabled by default** and why.

- [ ] **Decide the intended default surface.**
  - [ ] Either update `README.md` to describe the actual default
        surface, **or**
  - [ ] Reduce the default-enabled set to a genuinely minimal core and
        make the rest opt-in.

- [ ] **Add a test asserting the default-enabled set matches
      documentation.**

---

## P3 — Documentation polish

- [ ] **Add a `docs/development/` index** linking to testing, CI,
      bootstrap, and release docs.

- [ ] **Update `docs/architecture/plugins.md` inventory** with a
      pinned / default-branch column per plugin.

- [ ] **Add a troubleshooting doc** for common bootstrap failures
      (network, Git missing, wrong Neovim version).

- [ ] **Clarify in `docs/platforms/windows/`** what each bootstrap script
      modifies, with before/after directory listings.

- [ ] **Add `CHANGELOG.md`** if missing, and record the pinning /
      bootstrap changes.

- [ ] **Add badges:** CI, license, minimum Neovim version.

- [ ] **Add a “Security” section** to `README.md` linking to
      `SECURITY.md`.

- [ ] **Audit all in-repo docs for stale stage references** after the
      roadmap update in P0.

- [ ] **Review the `docs/` tree for case-insensitive collisions** that
      would break on case-sensitive filesystems.

- [ ] **Add a short “Architecture at a glance” diagram** (text or
      mermaid) to `README.md` if not already present.

---

## P3 — Housekeeping

- [ ] **Add `.editorconfig`** if absent — rules for Lua, Markdown,
      PowerShell, CMake, Rust.

- [ ] **Add `dependabot.yml` or Renovate config** for GitHub Actions
      versions. Do **not** enable automated plugin PRs — those are
      lockfile-managed.

- [ ] **Verify `.gitignore`** excludes local `stdpath` artifacts and
      editor/OS files, and explicitly does **not** ignore
      `nvim-pack-lock.json`. Add a negative rule if any broad pattern
      could catch it.

- [ ] **Add pre-commit hooks** (optional, via `lefthook` or
      `.pre-commit-config.yaml`) running StyLua and markdownlint locally.

- [ ] **Add a `scripts/` README** documenting every script and its
      expected invocation.

- [ ] **Ensure `LICENSE`** is present and matches the claim in
      `README.md`.

---

## Sequencing

Work in this order. Earlier items unblock later ones.

1. **P0 lockfile + pinning + CI lockfile check** — unblocks the
   reproducibility claim.
2. **P0 startup / provisioning separation + offline tests** — unblocks
   the reliability claim.
3. **P0 Windows bootstrap pinning + hashes + audit** — unblocks the
   security claim.
4. **P0 link fixes + link checker** — unblocks the documentation claim.
5. **P1 CI workflow + behavioral tests + keymap-conflict check** — makes
   the above durable.
6. **P2 code fixes + minimum-version CI + default-surface decision** —
   hardens quality.
7. **P3 documentation and housekeeping** — polish.

---

## Definition of done for “distribution-ready”

A release is distribution-ready when **all** of the following hold:

- [ ] `nvim-pack-lock.json` is committed; a clean install reproduces it
      byte-for-byte in CI.
- [ ] Neovim starts offline with installed plugins; fails loudly (never
      hangs) when plugins are missing.
- [ ] The Windows bootstrap installs from a tagged release with verified
      SHA-256 hashes; no script is fetched from a mutable branch.
- [ ] Zero broken internal documentation links; the link checker is
      enforced in CI.
- [ ] CI is green on Linux and Windows × (Neovim 0.12.0, latest stable).
- [ ] Behavioral tests exist for LSP attach, formatter resolution, DAP
      registration, keymap registration, and plugin load order.
- [ ] The keymap-conflict check is enforced in CI.
- [ ] `README.md` accurately describes the default-enabled language
      surface and the reproducibility contract.
- [ ] `SECURITY.md` exists and describes the pinning and verification
      model.
- [ ] A tagged release exists and is referenced by the platform install
      instructions.

When every box above is checked, this file can be replaced with a short
“release readiness” note or removed. Until then, it is the source of truth
for what remains before the project can be recommended broadly.
