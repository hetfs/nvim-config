# Provision and verify Tree-sitter CLI and compiler prerequisites.
#
# This file is intended to be dot-sourced by win-depend.ps1.
# Dot-sourcing defines functions only. It does not install anything.
#
# Explicit entry point:
#   Initialize-WinDependTreesitter
#
# Requirements:
#   - Shared infrastructure from 00-core.ps1
#   - Tree-sitter CLI >= 0.26.1
#   - GCC
#   - G++
#
# Shared core functions:
#   Get-WinDependState
#   Get-OrInstallCommand
#   Invoke-Step
#   Write-Status

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------------------
# Tree-sitter configuration
# ---------------------------------------------------------------------------

$script:WinDependTreeSitterMinimumVersion = [version]"0.26.1"

# ---------------------------------------------------------------------------
# Tree-sitter initialization
# ---------------------------------------------------------------------------

function Initialize-WinDependTreesitter {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if (-not $state.Initialized) {
        throw "Core infrastructure has not been initialized. Run Initialize-WinDependCore first."
    }

    # Ensure the shared state exposes the properties used by this module.
    foreach ($property in @(
        "TreeSitterPath",
        "TreeSitterVersion"
    )) {
        if ($state.PSObject.Properties.Name -notcontains $property) {
            $state | Add-Member `
                -MemberType NoteProperty `
                -Name $property `
                -Value $null
        }
    }

    # -----------------------------------------------------------------------
    # Install and verify the Tree-sitter CLI independently.
    # -----------------------------------------------------------------------

    Invoke-Step -Name "Install and verify Tree-sitter CLI" -Action {

        $treeSitterPath = Get-OrInstallCommand `
            -Name "tree-sitter.exe" `
            -PackageId $script:WinDependPackages.TreeSitter

        if ([string]::IsNullOrWhiteSpace($treeSitterPath)) {
            throw "Tree-sitter installation did not return a valid executable path."
        }

        $versionOutput = @(& $treeSitterPath --version 2>&1)
        $exitCode = $LASTEXITCODE

        $versionText = ($versionOutput | ForEach-Object {
            [string]$_
        }) -join " "

        if ($exitCode -ne 0) {
            throw "Tree-sitter version check failed with exit code ${exitCode}. Output: $versionText"
        }

        if ($versionText -notmatch '^(?:tree-sitter\s+)?(?<Version>\d+\.\d+\.\d+)(?:\s|$)') {
            throw "Unable to determine the Tree-sitter CLI version. Output: $versionText"
        }

        try {
            $installedVersion = [version]$Matches.Version
        }
        catch {
            throw "Tree-sitter returned an invalid version: $($Matches.Version)"
        }

        if ($installedVersion -lt $script:WinDependTreeSitterMinimumVersion) {
            throw "Tree-sitter $installedVersion is too old. Required version: $script:WinDependTreeSitterMinimumVersion or newer."
        }

        $state.TreeSitterPath = $treeSitterPath
        $state.TreeSitterVersion = $installedVersion.ToString()

        Write-Status -Level OK -Message "Tree-sitter $installedVersion verified: $treeSitterPath"
    } | Out-Null

    # -----------------------------------------------------------------------
    # Verify compiler prerequisites independently.
    #
    # The compiler module is responsible for installing and configuring
    # GCC/G++. This module only verifies their availability.
    # -----------------------------------------------------------------------

    Invoke-Step -Name "Verify Tree-sitter compiler prerequisites" -Action {

        $gccPath = $state.GccPath
        $gppPath = $state.GppPath

        if ([string]::IsNullOrWhiteSpace($gccPath) -or
            -not (Test-Path -LiteralPath $gccPath -PathType Leaf)) {
            throw "GCC is unavailable. Run Initialize-WinDependCompiler first."
        }

        if ([string]::IsNullOrWhiteSpace($gppPath) -or
            -not (Test-Path -LiteralPath $gppPath -PathType Leaf)) {
            throw "G++ is unavailable. Run Initialize-WinDependCompiler first."
        }

        # Verify GCC is executable.
        $gccVersionOutput = @(& $gccPath --version 2>&1)
        $gccExitCode = $LASTEXITCODE

        $gccVersionText = ($gccVersionOutput | ForEach-Object {
            [string]$_
        }) -join " "

        if ($gccExitCode -ne 0) {
            throw "GCC prerequisite check failed with exit code ${gccExitCode}. Output: $gccVersionText"
        }

        if ($gccVersionText -notmatch '(?i)^gcc(?:\.exe)?\s+\(.*\)\s+\d+\.\d+') {
            throw "GCC returned an invalid version string. Output: $gccVersionText"
        }

        # Verify G++ is executable.
        $gppVersionOutput = @(& $gppPath --version 2>&1)
        $gppExitCode = $LASTEXITCODE

        $gppVersionText = ($gppVersionOutput | ForEach-Object {
            [string]$_
        }) -join " "

        if ($gppExitCode -ne 0) {
            throw "G++ prerequisite check failed with exit code ${gppExitCode}. Output: $gppVersionText"
        }

        if ($gppVersionText -notmatch '(?i)^g\+\+(?:\.exe)?\s+\(.*\)\s+\d+\.\d+') {
            throw "G++ returned an invalid version string. Output: $gppVersionText"
        }

        Write-Status -Level OK -Message "GCC prerequisite verified: $gccPath"
        Write-Status -Level OK -Message "G++ prerequisite verified: $gppPath"
    } | Out-Null

    return $state
}

