# Provision navigation tools.
#
# This file is intended to be dot-sourced by bootstrap.ps1.
# Dot-sourcing defines functions only. It does not install anything.
#
# Explicit entry point:
#   Initialize-WinDependNavigation
#
# Requirements:
#   - Shared infrastructure from 00-core.ps1
#
# Tools:
#   - fd (fd.exe)
#
# Shared core functions:
#   Get-WinDependState
#   Get-OrInstallCommand
#   Invoke-Step
#   Write-Status

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------------------
# Navigation tools initialization
# ---------------------------------------------------------------------------

function Initialize-WinDependNavigation {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if (-not $state.Initialized) {
        throw "Core infrastructure has not been initialized. Run Initialize-WinDependCore first."
    }

    # Ensure the shared state exposes the property used by this module.
    if ($state.PSObject.Properties.Name -notcontains "FdPath") {
        $state | Add-Member `
            -MemberType NoteProperty `
            -Name FdPath `
            -Value $null
    }

    Invoke-Step -Name "Install and verify fd" -Action {

        # -------------------------------------------------------------------
        # Install and locate fd
        # -------------------------------------------------------------------

        $fdPath = Get-OrInstallCommand `
            -Name "fd.exe" `
            -PackageId $script:WinDependPackages.Fd

        if ([string]::IsNullOrWhiteSpace($fdPath)) {
            throw "fd installation did not return a valid executable path."
        }

        # -------------------------------------------------------------------
        # Verify fd
        # -------------------------------------------------------------------

        $versionOutput = @(& $fdPath --version 2>&1)
        $exitCode = $LASTEXITCODE

        $versionText = ($versionOutput | ForEach-Object {
                [string]$_
            }) -join " "

        if ($exitCode -ne 0) {
            throw "fd version check failed with exit code ${exitCode}. Output: $versionText"
        }

        if ($versionText -notmatch '^fd\s+\d+\.\d+\.\d+') {
            throw "fd returned an invalid version string. Output: $versionText"
        }

        # -------------------------------------------------------------------
        # Update shared dependency state
        # -------------------------------------------------------------------

        $state.FdPath = $fdPath

        Write-Status -Level OK -Message "fd verified: $versionText"
        Write-Status -Level OK -Message "Executable: $fdPath"
    } | Out-Null

    return $state
}

