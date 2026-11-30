# Git Recovery Guide: Restoring the Neovim Configuration

## 1. Purpose

This guide documents how to recover the `nvim-config` repository when accidental edits, file replacements, deletions, or commits damage the Neovim configuration.

The recovery process prioritizes:

- Preserving existing configuration files and local work.
- Recovering known-good versions from Git history.
- Limiting recovery changes to the affected files.
- Avoiding unnecessary changes to unrelated configuration.
- Preserving local and remote Git history whenever possible.
- Validating recovered files before committing or pushing changes.

**Repository:** https://github.com/hetfs/nvim-config

**Example local repository:**

```powershell
C:\Users\Administrator\Desktop\nvim-config
```

The local path is an example. Adjust it to match your repository location.

## 2. Understand Git recovery options

Git provides several commands for inspecting and recovering repository state.

| Command | Purpose |
| --- | --- |
| `git status` | Inspect staged, unstaged, and untracked changes. |
| `git log` | Inspect commit history. |
| `git show` | Inspect a commit or a file from a specific commit. |
| `git reflog` | Locate previous branch and `HEAD` positions. |
| `git branch` | Create, inspect, and delete branches. |
| `git diff` | Compare working-tree, staged, and committed changes. |
| `git restore` | Restore files from the index or a specified commit. |
| `git revert` | Create a new commit that reverses an earlier commit. |
| `git reset` | Move the current branch to another commit. |

Choose the recovery method according to the problem:

- **One damaged file:** Prefer `git restore`.
- **Several damaged files:** Restore only the affected paths.
- **Published bad commit:** Prefer `git revert`.
- **Accidental local commit:** Consider `git reset` after preserving the current state.
- **Lost branch or previous `HEAD` position:** Inspect `git reflog`.

Do not use `git reset --hard` as the default recovery method. It can permanently discard uncommitted changes.

## 3. Step 1: Inspect the repository

Open PowerShell and navigate to the repository:

```powershell
Set-Location C:\Users\Administrator\Desktop\nvim-config
```

Confirm the current branch and working-tree state:

```powershell
git branch --show-current
git status
```

Inspect recent commits:

```powershell
git log -5 --oneline
```

Check whether the local branch tracks a remote branch:

```powershell
git branch -vv
```

This establishes the current repository state before recovery begins.

Do not proceed with destructive commands until you understand which changes are committed, staged, unstaged, or untracked.

## 4. Step 2: Preserve the current state

Before recovering files, preserve any work that may still be needed.

### Create a backup branch

Create a branch pointing to the current commit:

```powershell
git branch backup-before-recovery
```

If that branch already exists, choose a different name rather than overwriting it.

Verify the branch:

```powershell
git branch --list
```

A backup branch preserves the current commit and its history. It does not preserve uncommitted changes.

### Preserve staged and unstaged changes

Create separate patches:

```powershell
git diff > ..\nvim-config-before-recovery.patch
git diff --cached > ..\nvim-config-staged-before-recovery.patch
```

These commands preserve tracked unstaged and staged changes separately.

They do not include untracked files. Inspect those with:

```powershell
git status --short
```

Copy important untracked files separately before proceeding.

If the repository contains changes that should be preserved together, another option is to create a temporary commit on a dedicated recovery branch. Do not commit unrelated or sensitive files accidentally.

## 5. Step 3: Find the previous working version

Inspect the history of the affected file:

```powershell
git log --oneline --all -- lua/config/options.lua
```

Replace `lua/config/options.lua` with the path of the file being recovered.

Inspect a particular version without changing the working tree:

```powershell
git show COMMIT_ID:lua/config/options.lua
```

For example:

```powershell
git show 68cc00a:lua/config/options.lua
```

To inspect the commit itself:

```powershell
git show --stat 68cc00a
```

If the required commit is difficult to locate, inspect the reference history:

```powershell
git reflog --all
```

The reflog records recent movements of Git references, including previous `HEAD` positions and branch updates. It can help locate commits that are no longer reachable from the current branch.

A reflog entry is local to the repository. It is not a substitute for a remote backup.

## 6. Step 4: Recover an individual configuration file

When only one file is damaged, restore that file instead of rolling back the entire repository.

Use:

```powershell
git restore --source=COMMIT_ID -- lua/config/options.lua
```

Example:

```powershell
git restore --source=68cc00a -- lua/config/options.lua
```

This restores the tracked file from the selected commit into the working tree. It does not create a commit.

Inspect the result:

```powershell
git diff -- lua/config/options.lua
git status --short
```

Repeat the operation for other affected files as necessary.

**Important:** `git restore` can overwrite the current working-tree version of the selected file. Preserve any changes you still need before running it.

By default, this command restores the working tree. It does not reset the index. If the file is also staged and you intend to replace the staged version, handle the index deliberately and inspect the result with `git diff --cached`.

## 7. Step 5: Recover multiple files

To restore several files from the same commit:

```powershell
git restore --source=COMMIT_ID -- `
    lua/config/options.lua `
    lua/config/keymaps.lua `
    lua/config/autocmds.lua
```

Replace these paths with the actual files being recovered.

To restore a directory:

```powershell
git restore --source=COMMIT_ID -- lua/config/
```

**Caution:** Restoring a directory replaces the working-tree versions of all matching tracked files in that directory with their versions from the selected commit. This may overwrite newer changes.

For safer recovery, restore individual files whenever possible.

After restoring multiple files, inspect the complete result:

```powershell
git status --short
git diff
```

## 8. Step 6: Compare and inspect the recovered configuration

Before committing, inspect the changes:

```powershell
git diff
```

For a specific file:

```powershell
git diff -- lua/config/options.lua
```

Check for whitespace errors:

```powershell
git diff --check
```

Confirm that:

- Only the intended files have changed.
- Existing configuration sections remain intact.
- No unrelated settings or mappings have been removed.
- The recovered content comes from the intended commit.
- No accidental formatting or line-ending changes were introduced.

For example, when modifying `lua/config/options.lua`, verify that all existing sections remain present:

- Shell
- Editor Behavior
- Indentation
- Search
- Window Management and Scrolling
- Display and Interface
- Clipboard
- Grep
- Folding
- Responsiveness and Input Timing
- Completion
- Diagnostics
- Files and Undo

Do not replace an entire configuration file when only one section needs modification.

## 9. Step 7: Validate the recovered configuration

For Neovim Lua configuration files, run the project's syntax checks where available.

For example:

```powershell
nvim --headless -u NONE `
    -c "lua assert(loadfile('lua/config/options.lua'))" `
    -c "qa"
```

This checks whether the selected Lua file can be parsed. It does not verify that the file works correctly when loaded by the complete configuration.

Then launch Neovim using the actual configuration:

```powershell
nvim
```

Check for startup errors and confirm that the restored behavior works as expected.

Run applicable project checks, including:

- Lua syntax checks.
- Configuration smoke tests.
- Formatting checks.
- Relevant language or plugin validation.
- `git diff --check`.

Successful syntax validation alone does not establish that the configuration behaves correctly. Verify the affected functionality in a real Neovim session.

## 10. Step 8: Commit the recovered configuration

Once the recovered files have passed inspection and validation, stage only the files intended for recovery.

For example:

```powershell
git add lua/config/options.lua
```

Review the staged changes:

```powershell
git diff --cached
git diff --cached --check
```

Confirm that no unrelated files have been staged:

```powershell
git status
```

Commit the recovery:

```powershell
git commit -m "restore previous Neovim configuration"
```

This creates a new commit without rewriting existing Git history.

## 11. Step 9: Push and verify the recovery

Push the recovery commit to the appropriate remote branch:

```powershell
git push origin main
```

Verify synchronization:

```powershell
git status
git log -3 --oneline
```

Expected status when the local branch is synchronized and the working tree is clean:

```text
On branch main
Your branch is up to date with 'origin/main'.

nothing to commit, working tree clean
```

The local repository and GitHub should now contain the recovered configuration.

If the push is rejected, inspect the remote changes before attempting another push. Do not force-push simply to bypass a rejected update.

## 12. Recovering after an accidental commit

If a broken configuration has already been committed, first inspect the commit:

```powershell
git log -5 --oneline
git show --stat COMMIT_ID
```

Choose the recovery approach based on whether the commit has been published and whether history rewriting is appropriate.

### Option A: Use `git revert` (recommended for published commits)

If the bad commit has already been pushed and you want to preserve shared history:

```powershell
git revert COMMIT_ID
git push origin main
```

Git creates a new commit that reverses the changes introduced by the selected commit.

This is generally the safest approach for shared branches because it does not rewrite existing history.

Review the resulting changes before pushing:

```powershell
git show --stat HEAD
git show --format=fuller HEAD
```

If the commit cannot be reverted cleanly, resolve the conflicts carefully and validate the resulting configuration.

### Option B: Use `git reset` (when intentionally rewriting history)

Use `git reset` only when you deliberately want to move the current branch to an earlier commit.

First preserve the current commit:

```powershell
git branch backup-before-reset
```

Inspect the recent history:

```powershell
git log -5 --oneline
```

Move the current branch back one commit:

```powershell
git reset --hard HEAD~1
```

Verify the result:

```powershell
git status
git log -3 --oneline
```

**Warning:** `git reset --hard` discards staged and unstaged tracked changes in the working tree. Preserve anything important before using it.

If the removed commit had already been pushed, updating the remote branch requires rewriting its history:

```powershell
git push --force-with-lease origin main
```

This changes published branch history. Coordinate with anyone else using the branch and inspect the remote state before proceeding.

Use `--force-with-lease`, not plain `--force`, to reduce the risk of overwriting remote work added by someone else.

Do not use this approach merely to undo a file change. Prefer `git restore` for individual files or `git revert` for published commits.

## 13. Recovering a deleted backup branch

If a recovery branch is accidentally deleted, its commit may still be recoverable.

Inspect the reflog:

```powershell
git reflog --all
```

Find the commit that the deleted branch pointed to.

Recreate the branch:

```powershell
git branch recovery-branch COMMIT_ID
```

For example:

```powershell
git branch recovery-branch f46a4a5
```

Verify the branch:

```powershell
git log -1 --oneline recovery-branch
git branch --list
```

If the commit still exists locally, this recreates a branch pointing to it.

If the commit is no longer available locally, check whether it exists on a remote or in another clone. Git cannot recover an object that has been permanently pruned and has no remaining copy.

## 14. Step 10: Clean up temporary recovery branches

Keep the backup branch until the recovery has been fully verified and safely committed.

List local branches:

```powershell
git branch
```

When you are certain that the recovered configuration is correct and the backup is no longer needed, remove the temporary branch:

```powershell
git branch -d backup-before-recovery
```

If Git reports that the branch is not fully merged, inspect its commits before deciding whether to force-delete it.

Only when you are certain that its commits are no longer needed should you use:

```powershell
git branch -D backup-before-recovery
```

The `-D` option deletes the branch reference even when Git considers it unmerged. It does not delete the current branch or working files, but it can make commits harder to locate later.

## 15. Historical recovery example: `lua/config/options.lua`

This section records a recovery previously performed in this repository. It documents the actual recovery approach rather than prescribing it as the default method for future incidents.

### Initial problem

A revised PowerShell shell configuration accidentally replaced the complete `lua/config/options.lua` file, removing existing Neovim option sections.

The incorrect change had already been committed and pushed.

### Recovery procedure

A backup branch was created:

```powershell
git branch backup-before-reset
```

The previous commit was restored:

```powershell
git reset --hard HEAD~1
```

The remote branch was synchronized with the restored history:

```powershell
git push --force-with-lease
```

The original file was inspected:

```powershell
git show HEAD:lua/config/options.lua
```

The incorrect version was compared with the original:

```powershell
git show backup-before-reset:lua/config/options.lua
git diff HEAD backup-before-reset -- lua/config/options.lua
```

The original full configuration was preserved, and only the Windows PowerShell shell section was updated.

After validation, the corrected file was committed:

```powershell
git add lua/config/options.lua

git commit -m "improve Windows PowerShell shell configuration"

git push
```

### Recorded final state

The final recovery commit was:

```text
82fb4d9 improve Windows PowerShell shell configuration
```

The repository was synchronized with GitHub:

```text
On branch main
Your branch is up to date with 'origin/main'.

nothing to commit, working tree clean
```

The temporary branch was subsequently deleted:

```powershell
git branch -D backup-before-reset
```

This completed the recorded recovery.

**Note:** This historical example used `reset --hard` and a force-with-lease push because the recovery involved an already-published commit and an intentional history rewrite. For ordinary future recovery, prefer restoring affected files or reverting published commits.

## 16. Recommended recovery workflow

For future configuration changes, follow this sequence:

1. Inspect the current branch and working-tree status.
2. Preserve staged, unstaged, and untracked work.
3. Create a backup branch before risky recovery operations.
4. Identify the correct previous commit.
5. Restore only the affected files whenever possible.
6. Inspect the complete diff for unintended changes.
7. Run syntax checks and relevant tests.
8. Stage only the intended recovery files.
9. Review the staged diff before committing.
10. Commit the recovery with a descriptive message.
11. Push to the appropriate remote branch.
12. Verify that the local branch is synchronized and the working tree is clean.
13. Remove temporary recovery branches only after verification.

## 17. Recovery rules

- Never replace an entire configuration file when only one section needs modification.
- Never run `git reset --hard` without understanding which changes will be discarded.
- Preserve uncommitted and untracked work before destructive recovery operations.
- Prefer `git restore` for individual file recovery.
- Prefer `git revert` for undoing published commits without rewriting history.
- Use `git reflog` to locate previous branch or `HEAD` positions.
- Inspect `git diff` and `git diff --cached` before committing.
- Avoid force-pushing unless history rewriting is intentional and coordinated.
- Use `--force-with-lease` instead of plain `--force` when a force-push is necessary.
- Keep recovery commits focused and descriptive.
- Validate recovered behavior in Neovim, not just through syntax checks.

---

**Project principle:** Preserve the existing architecture. Recover only what is necessary. Validate before committing.

## References

- [Git Restore](https://git-scm.com/docs/git-restore)
- [Git Log](https://git-scm.com/docs/git-log)
- [Git Reflog](https://git-scm.com/docs/git-reflog)
- [Git Revert](https://git-scm.com/docs/git-revert)
- [Git Reset](https://git-scm.com/docs/git-reset)
- [Git Branch](https://git-scm.com/docs/git-branch)
- [Git Diff](https://git-scm.com/docs/git-diff)
