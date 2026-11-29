[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param(
    [Parameter()]
    [string]$DocsPath = (Join-Path (Get-Location).Path 'docs')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Documentation migration map.
# All paths are relative to the documentation directory.
$moves = @(
    # Architecture
    @{ Source = 'architecture/architecture.md'; Destination = 'architecture/architecture.md' }
    @{ Source = 'architecture/adding-a-language.md'; Destination = 'architecture/adding-a-language.md' }
    @{ Source = 'architecture/external-tools.md'; Destination = 'architecture/external-tools.md' }
    @{ Source = 'architecture/langs-support.md'; Destination = 'architecture/langs-support.md' }
    @{ Source = 'architecture/lsp.md'; Destination = 'architecture/lsp.md' }
    @{ Source = 'architecture/restart.md'; Destination = 'architecture/restart.md' }
    @{ Source = 'architecture/roadmap.md'; Destination = 'architecture/roadmap.md' }
    @{ Source = 'architecture/Keymap.md'; Destination = 'architecture/keymaps.md' }

    # Decisions
    @{ Source = 'decisions/language-packs.md'; Destination = 'decisions/language-packs.md' }
    @{ Source = 'decisions/lspconfig.md'; Destination = 'decisions/lspconfig.md' }

    # Languages: C and C++
    @{ Source = 'architecture/C-support.md'; Destination = 'languages/c/support.md' }
    @{ Source = 'architecture/CPP-support.md'; Destination = 'languages/cpp/support.md' }

    # Languages: general-purpose
    @{ Source = 'architecture/Go-support.md'; Destination = 'languages/go/support.md' }
    @{ Source = 'architecture/javascript-support.md'; Destination = 'languages/javascript/support.md' }
    @{ Source = 'architecture/lua-support.md'; Destination = 'languages/lua/support.md' }
    @{ Source = 'architecture/PowerShell-support.md'; Destination = 'languages/powershell/support.md' }
    @{ Source = 'architecture/python-support.md'; Destination = 'languages/python/support.md' }
    @{ Source = 'architecture/rust-support.md'; Destination = 'languages/rust/support.md' }
    @{ Source = 'architecture/shell-support.md'; Destination = 'languages/shell/support.md' }

    # Languages: Markdown
    @{ Source = 'architecture/markdown-support.md'; Destination = 'languages/markdown/support.md' }
    @{ Source = 'architecture/markdown-linting.md'; Destination = 'languages/markdown/linting.md' }
    @{ Source = 'architecture/mdx-support.md'; Destination = 'languages/markdown/mdx-support.md' }

    # Languages: data formats and tools
    @{ Source = 'architecture/data-pack.md'; Destination = 'languages/data/data-pack.md' }
    @{ Source = 'architecture/json-support.md'; Destination = 'languages/data/json.md' }
    @{ Source = 'architecture/jq-support.md'; Destination = 'languages/data/jq.md' }
    @{ Source = 'architecture/sql-support.md'; Destination = 'languages/data/sql.md' }
    @{ Source = 'architecture/toml-support.md'; Destination = 'languages/data/toml.md' }
    @{ Source = 'architecture/yaml-support.md'; Destination = 'languages/data/yaml.md' }

    # Languages: development and infrastructure tools
    @{ Source = 'architecture/docker-support.md'; Destination = 'languages/docker/support.md' }
    @{ Source = 'architecture/web-support.md'; Destination = 'languages/web/support.md' }

    # Platforms: Linux
    @{ Source = 'architecture/linux-install.md'; Destination = 'platforms/linux/installation.md' }

    # Platforms: Windows
    @{ Source = 'architecture/win-install.md'; Destination = 'platforms/windows/installation.md' }
    @{ Source = 'architecture/win-tar-config.md'; Destination = 'platforms/windows/configuration.md' }
    @{ Source = 'architecture/rust-win-install-guide.md'; Destination = 'platforms/windows/rust-installation.md' }

    # Plugins: general
    @{ Source = 'architecture/plugin-inventory.md'; Destination = 'plugins/plugin-inventory.md' }
    @{ Source = 'plugins/plugin-policy.md'; Destination = 'plugins/plugin-policy.md' }
    @{ Source = 'architecture/ai.md'; Destination = 'plugins/ai.md' }

    # Plugins: completion
    @{ Source = 'architecture/blink-completion.md'; Destination = 'plugins/completion/blink-cmp.md' }
    @{ Source = 'plugins/blink-cmp-completion-test.md'; Destination = 'plugins/completion/blink-cmp-completion-test.md' }

    # Plugins: debugging
    @{ Source = 'architecture/dap-config.md'; Destination = 'plugins/debugging/dap-config.md' }

    # Plugins: testing
    @{ Source = 'plugins/neotest.md'; Destination = 'plugins/testing/neotest.md' }

    # Plugins: syntax
    @{ Source = 'plugins/treesitter.md'; Destination = 'plugins/syntax/treesitter.md' }

    # Maintenance
    @{ Source = 'maintenance/git-recovery.md'; Destination = 'maintenance/git-recovery.md' }

    # Testing
    @{ Source = 'Keymap-test.md'; Destination = 'testing/keymap-test.md' }
)

# Resolve and validate the documentation root.
if (-not (Test-Path -LiteralPath $DocsPath -PathType Container)) {
    throw "Documentation directory not found: $DocsPath"
}

$docsRoot = (Resolve-Path -LiteralPath $DocsPath).Path

Write-Host ''
Write-Host 'Documentation migration' -ForegroundColor Cyan
Write-Host "Source directory: $docsRoot"
Write-Host ''

# Build the migration plan and validate every entry before moving files.
$plan = [System.Collections.Generic.List[object]]::new()
$missing = [System.Collections.Generic.List[string]]::new()
$conflicts = [System.Collections.Generic.List[string]]::new()

$destinationPaths = [System.Collections.Generic.HashSet[string]]::new(
    [System.StringComparer]::OrdinalIgnoreCase
)

foreach ($entry in $moves) {
    $source = Join-Path $docsRoot $entry.Source
    $destination = Join-Path $docsRoot $entry.Destination

    # Reject duplicate destinations in the migration map.
    if (-not $destinationPaths.Add($entry.Destination)) {
        throw "Duplicate destination in migration map: $($entry.Destination)"
    }

    # Check whether the source and destination are the same relative path.
    # These entries are intentionally retained in their current locations.
    if ($entry.Source -eq $entry.Destination) {
        if (Test-Path -LiteralPath $source -PathType Leaf) {
            Write-Host "[KEEP] Already in the correct location: $($entry.Source)" -ForegroundColor DarkGray
        }
        else {
            $missing.Add($entry.Source)
        }

        continue
    }

    $sourceExists = Test-Path -LiteralPath $source -PathType Leaf
    $destinationExists = Test-Path -LiteralPath $destination -PathType Leaf

    # Both files exist at different paths: never overwrite either file.
    if ($sourceExists -and $destinationExists) {
        $conflicts.Add(
            "Source: $($entry.Source) | Destination: $($entry.Destination)"
        )

        continue
    }

    # The source is absent, but the destination exists.
    # This usually means the document was already migrated.
    if (-not $sourceExists) {
        if ($destinationExists) {
            Write-Host "[SKIP] Already organized: $($entry.Destination)" -ForegroundColor DarkGray
        }
        else {
            $missing.Add($entry.Source)
        }

        continue
    }

    # The source exists and the destination does not.
    $plan.Add(
        [PSCustomObject]@{
            Source              = $source
            Destination         = $destination
            RelativeSource      = $entry.Source
            RelativeDestination = $entry.Destination
        }
    )
}

# Abort before making changes if any destination conflicts exist.
if ($conflicts.Count -gt 0) {
    Write-Host ''
    Write-Host 'Migration aborted. Destination conflicts were found:' -ForegroundColor Red

    foreach ($conflict in $conflicts) {
        Write-Host "  $conflict" -ForegroundColor Red
    }

    throw 'Resolve the destination conflicts before running the migration again.'
}

# Report missing documents without stopping the migration.
if ($missing.Count -gt 0) {
    Write-Host ''
    Write-Host 'Optional or missing source documents:' -ForegroundColor Yellow

    foreach ($file in $missing) {
        Write-Host "  $file" -ForegroundColor DarkYellow
    }
}

# Nothing needs to be moved.
if ($plan.Count -eq 0) {
    Write-Host ''
    Write-Host 'No documents need to be moved.' -ForegroundColor Green
    Write-Host ''
    return
}

Write-Host ''
Write-Host "Documents to organize: $($plan.Count)" -ForegroundColor Cyan
Write-Host ''

$moved = 0

# Execute the validated migration plan.
foreach ($item in $plan) {
    $description = "$($item.RelativeSource) -> $($item.RelativeDestination)"

    if ($PSCmdlet.ShouldProcess($description, 'Move documentation')) {
        $destinationDirectory = Split-Path -Parent $item.Destination

        # Create the destination directory when necessary.
        if (-not (Test-Path -LiteralPath $destinationDirectory -PathType Container)) {
            New-Item -ItemType Directory -Path $destinationDirectory -Force |
                Out-Null
        }

        # Move-Item does not overwrite an existing destination because
        # destination conflicts were checked before execution.
        Move-Item -LiteralPath $item.Source -Destination $item.Destination

        $moved++

        Write-Host "[MOVED] $description" -ForegroundColor Green
    }
}

Write-Host ''

if ($WhatIfPreference) {
    Write-Host "Preview complete. $($plan.Count) document(s) would be moved." -ForegroundColor Cyan
}
else {
    Write-Host "Migration complete. $moved document(s) moved." -ForegroundColor Green
}

Write-Host ''

