# Provision search tools.
#
# This file is intended to be dot-sourced by bootstrap.ps1.
# Dot-sourcing defines functions only. It does not install anything.
#
# Explicit entry point:
#   Initialize-WinDependSearch
#
# Requirements:
#   - Shared infrastructure from 00-core.ps1
#
# Tools:
#   - ripgrep (rg.exe)
#   - fzf (fzf.exe)
#
# Shared core functions:
#   Get-WinDependState
#   Get-OrInstallCommand
#   Invoke-Step
#   Write-Status

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------------------
# Search tools initialization
# ---------------------------------------------------------------------------

function Initialize-WinDependSearch {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if (-not $state.Initialized) {
        throw "Core infrastructure has not been initialized. Run Initialize-WinDependCore first."
    }

    # Ensure the shared state exposes the properties used by this module.
    foreach ($property in @(
        "RipgrepPath",
        "FzfPath"
    )) {
        if ($state.PSObject.Properties.Name -notcontains $property) {
            $state | Add-Member `
                -MemberType NoteProperty `
                -Name $property `
                -Value $null
        }
    }

    # -----------------------------------------------------------------------
    # Install and verify ripgrep independently.
    # -----------------------------------------------------------------------

    Invoke-Step -Name "Install and verify ripgrep" -Action {

        $rgPath = Get-OrInstallCommand `
            -Name "rg.exe" `
            -PackageId $script:WinDependPackages.Ripgrep

        if ([string]::IsNullOrWhiteSpace($rgPath)) {
            throw "ripgrep installation did not return a valid executable path."
        }

        $versionOutput = @(& $rgPath --version 2>&1)
        $exitCode = $LASTEXITCODE

        $versionText = ($versionOutput | ForEach-Object {
            [string]$_
        }) -join " "

        if ($exitCode -ne 0) {
            throw "ripgrep version check failed with exit code ${exitCode}. Output: $versionText"
        }

        if ($versionText -notmatch '^ripgrep\s+\d+\.\d+\.\d+') {
            throw "ripgrep returned an invalid version string. Output: $versionText"
        }

        $state.RipgrepPath = $rgPath

        Write-Status -Level OK -Message "ripgrep verified: $versionText"
        Write-Status -Level OK -Message "Executable: $rgPath"
    } | Out-Null

    # -----------------------------------------------------------------------
    # Install and verify fzf independently.
    #
    # A ripgrep failure must not prevent this check.
    # -----------------------------------------------------------------------

    Invoke-Step -Name "Install and verify fzf" -Action {

        $fzfPath = Get-OrInstallCommand `
            -Name "fzf.exe" `
            -PackageId $script:WinDependPackages.Fzf

        if ([string]::IsNullOrWhiteSpace($fzfPath)) {
            throw "fzf installation did not return a valid executable path."
        }

        $versionOutput = @(& $fzfPath --version 2>&1)
        $exitCode = $LASTEXITCODE

        $versionText = ($versionOutput | ForEach-Object {
            [string]$_
        }) -join " "

        if ($exitCode -ne 0) {
            throw "fzf version check failed with exit code ${exitCode}. Output: $versionText"
        }

        if ($versionText -notmatch '^\d+\.\d+\.\d+') {
            throw "fzf returned an invalid version string. Output: $versionText"
        }

        $state.FzfPath = $fzfPath

        Write-Status -Level OK -Message "fzf verified: $versionText"
        Write-Status -Level OK -Message "Executable: $fzfPath"
    } | Out-Null

    return $state
}

