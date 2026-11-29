# Provision and configure the Neovim Node.js provider.
#
# This file is intended to be dot-sourced by bootstrap.ps1.
# Dot-sourcing defines functions only. It does not install anything.
#
# Explicit entry point:
#   Initialize-WinDependNode
#
# Requirements:
#   - Shared infrastructure from 00-core.ps1
#   - Node.js
#   - npm
#   - Global npm package: neovim
#
# Shared core functions:
#   Get-WinDependState
#   Get-OrInstallCommand
#   Get-Application
#   Update-ProcessPath
#   Write-Status
#   Invoke-Step

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------------------
# Node.js provider initialization
# ---------------------------------------------------------------------------

function Initialize-WinDependNode {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if (-not $state.Initialized) {
        throw "Core infrastructure has not been initialized. Run Initialize-WinDependCore first."
    }

    # Ensure the shared state exposes all properties used by this module.
    foreach ($property in @(
        "NodePath",
        "NpmPath",
        "NodeProviderPackage"
    )) {
        if ($state.PSObject.Properties.Name -notcontains $property) {
            $state | Add-Member `
                -MemberType NoteProperty `
                -Name $property `
                -Value $null
        }
    }

    Invoke-Step -Name "Configure Neovim Node.js provider" -Action {

        # -------------------------------------------------------------------
        # Install and locate Node.js
        # -------------------------------------------------------------------

        $nodePath = Get-OrInstallCommand `
            -Name "node.exe" `
            -PackageId $script:WinDependPackages.Node

        if ([string]::IsNullOrWhiteSpace($nodePath)) {
            throw "Node.js installation did not return a valid executable path."
        }

        # Refresh PATH so newly installed executables and npm are discoverable.
        Update-ProcessPath

        # -------------------------------------------------------------------
        # Verify Node.js
        # -------------------------------------------------------------------

        $nodeVersionOutput = @(& $nodePath --version 2>&1)
        $nodeExitCode = $LASTEXITCODE

        $nodeVersionText = ($nodeVersionOutput | ForEach-Object {
            [string]$_
        }) -join " "

        if ($nodeExitCode -ne 0) {
            throw "Node.js version check failed with exit code ${nodeExitCode}. Output: $nodeVersionText"
        }

        if ($nodeVersionText -notmatch '^v\d+\.\d+\.\d+') {
            throw "Node.js returned an invalid version string. Output: $nodeVersionText"
        }

        # -------------------------------------------------------------------
        # Locate npm
        # -------------------------------------------------------------------

        $npmPath = Get-Application -Name "npm.cmd"

        if ([string]::IsNullOrWhiteSpace($npmPath)) {
            $npmPath = Get-Application -Name "npm"
        }

        if ([string]::IsNullOrWhiteSpace($npmPath)) {
            throw "npm was not found after installing Node.js."
        }

        # -------------------------------------------------------------------
        # Verify npm
        # -------------------------------------------------------------------

        $npmVersionOutput = @(& $npmPath --version 2>&1)
        $npmExitCode = $LASTEXITCODE

        $npmVersionText = ($npmVersionOutput | ForEach-Object {
            [string]$_
        }) -join " "

        if ($npmExitCode -ne 0) {
            throw "npm version check failed with exit code ${npmExitCode}. Output: $npmVersionText"
        }

        if ($npmVersionText -notmatch '^\d+\.\d+\.\d+') {
            throw "npm returned an invalid version string. Output: $npmVersionText"
        }

        Write-Status -Level OK -Message "Node.js verified: $nodeVersionText"
        Write-Status -Level OK -Message "npm verified: $npmVersionText"

        # -------------------------------------------------------------------
        # Install the Neovim Node.js provider
        # -------------------------------------------------------------------

        Write-Status -Level INFO -Message "Install global npm package: neovim"

        $installOutput = @(& $npmPath install --global neovim 2>&1)
        $installExitCode = $LASTEXITCODE

        if ($installExitCode -ne 0) {
            $installText = ($installOutput | ForEach-Object {
                [string]$_
            }) -join "`n"

            throw "Global installation of the neovim npm package failed with exit code ${installExitCode}. Output: $installText"
        }

        # -------------------------------------------------------------------
        # Verify the global package installation
        # -------------------------------------------------------------------

        $packageOutput = @(
            & $npmPath list --global --depth=0 neovim 2>&1
        )

        $packageExitCode = $LASTEXITCODE

        $packageText = ($packageOutput | ForEach-Object {
            [string]$_
        }) -join "`n"

        if ($packageExitCode -ne 0) {
            throw "The global neovim npm package could not be verified. Exit code: ${packageExitCode}. Output: $packageText"
        }

        if ($packageText -notmatch '(?m)(?:^|[\\/\s])neovim@') {
            throw "The global npm package listing did not confirm neovim. Output: $packageText"
        }

        # -------------------------------------------------------------------
        # Update shared dependency state
        # -------------------------------------------------------------------

        $state.NodePath = $nodePath
        $state.NpmPath = $npmPath
        $state.NodeProviderPackage = "neovim"

        Write-Status -Level OK -Message "Neovim Node.js provider package verified."
    } | Out-Null

    return $state
}

