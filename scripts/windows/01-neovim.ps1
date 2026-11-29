# Provision and verify Neovim.
#
# This file is intended to be dot-sourced by win-depend.ps1.
# Dot-sourcing defines functions only. It does not install anything.
#
# Runtime:
#   - PowerShell 7+
#
# Explicit entry point:
#   Initialize-WinDependNeovim
#
# Requirements:
#   - Shared infrastructure from 00-core.ps1
#   - Neovim >= 0.12.0

if ($PSVersionTable.PSVersion.Major -lt 7) {
    throw "PowerShell 7 or later is required. Current version: $($PSVersionTable.PSVersion)"
}

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------------------
# Neovim configuration
# ---------------------------------------------------------------------------

$script:WinDependNeovimMinimumVersion = [version]"0.12.0"

# ---------------------------------------------------------------------------
# Neovim version discovery
# ---------------------------------------------------------------------------

function Get-NeovimVersion {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string] $Executable
    )

    if (-not (Test-Path -LiteralPath $Executable -PathType Leaf)) {
        throw "Neovim executable was not found: $Executable"
    }

    $versionOutput = @(& $Executable --version 2>&1)
    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0) {
        throw "Neovim version check failed with exit code $exitCode."
    }

    if ($versionOutput.Count -eq 0) {
        throw "Neovim returned no version information."
    }

    $versionLine = [string]$versionOutput[0]

    if ($versionLine -notmatch '^NVIM v(?<Version>\d+\.\d+\.\d+)') {
        throw "Unable to determine the Neovim version. Output: $versionLine"
    }

    $versionText = $Matches.Version

    try {
        return [version]$versionText
    }
    catch {
        throw "Invalid Neovim version returned: $versionText"
    }
}

# ---------------------------------------------------------------------------
# Neovim provisioning and verification
# ---------------------------------------------------------------------------

function Get-OrInstallNeovim {
    [CmdletBinding()]
    param()

    $nvimPath = Get-OrInstallCommand `
        -Name "nvim.exe" `
        -PackageId $script:WinDependPackages.Neovim

    $installedVersion = Get-NeovimVersion -Executable $nvimPath

    if ($installedVersion -lt $script:WinDependNeovimMinimumVersion) {
        throw (
            "Neovim $installedVersion is too old. " +
            "Required version: $script:WinDependNeovimMinimumVersion or newer."
        )
    }

    Write-Status -Level OK -Message "Neovim $installedVersion verified: $nvimPath"

    return $nvimPath
}

# ---------------------------------------------------------------------------
# Neovim initialization
# ---------------------------------------------------------------------------

function Initialize-WinDependNeovim {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if (-not $state.Initialized) {
        throw "Core infrastructure has not been initialized. Run Initialize-WinDependCore first."
    }

    if (-not ($state.PSObject.Properties.Name -contains "NeovimPath")) {
        $state | Add-Member -MemberType NoteProperty -Name NeovimPath -Value $null
    }

    Invoke-Step -Name "Verify Neovim" -Action {
        $state.NeovimPath = Get-OrInstallNeovim
    } | Out-Null

    return $state
}

