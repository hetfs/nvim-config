# Install and verify external TOML tooling.
#
# This file is intended to be dot-sourced by bootstrap.ps1.
# Dot-sourcing defines functions only. Installation runs through
# Initialize-WinDependToml.
#
# Tools:
#   - Taplo: TOML language server and formatter
#
# Requirements:
#   - Windows Package Manager (winget)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------------------
# Tool configuration
# ---------------------------------------------------------------------------

$script:WinDependTomlPackageId = "tamasfe.taplo"
$script:WinDependTomlVersion = "0.10.0"

# ---------------------------------------------------------------------------
# Taplo installation and verification
# ---------------------------------------------------------------------------

function Test-WinDependTomlTaplo {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$ExecutablePath
    )

    if (-not (Test-Path -LiteralPath $ExecutablePath -PathType Leaf)) {
        throw "Taplo executable does not exist: $ExecutablePath"
    }

    $output = & $ExecutablePath --version 2>&1
    $exitCode = $LASTEXITCODE
    $reportedVersion = ($output | Out-String).Trim()

    if ($exitCode -ne 0) {
        throw "Unable to execute Taplo (exit code $exitCode): $reportedVersion"
    }

    if (
        $reportedVersion -notmatch (
            "(^|\s)v?$([regex]::Escape($script:WinDependTomlVersion))($|\s)"
        )
    ) {
        throw "Taplo version mismatch. Expected $($script:WinDependTomlVersion), received: $reportedVersion"
    }

    Write-Status -Level OK -Message "Taplo $reportedVersion"
    Write-Status -Level OK -Message "Executable: $ExecutablePath"

    return $reportedVersion
}

function Install-WinDependTomlTaplo {
    [CmdletBinding()]
    param()

    Write-Status -Level INFO -Message "Installing and verifying Taplo."

    $executablePath = Get-OrInstallCommand `
        -Name "taplo.exe" `
        -PackageId $script:WinDependTomlPackageId

    if (-not $executablePath) {
        throw "Taplo installation failed or taplo.exe could not be resolved."
    }

    $reportedVersion = Test-WinDependTomlTaplo `
        -ExecutablePath $executablePath

    return [PSCustomObject]@{
        Path    = $executablePath
        Version = $reportedVersion
    }
}

# ---------------------------------------------------------------------------
# Module initialization
# ---------------------------------------------------------------------------

function Initialize-WinDependToml {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if (-not $state.Initialized) {
        throw "Windows dependency core has not been initialized."
    }

    if (-not $IsWindows) {
        throw "TOML external tools provisioning is supported only on Windows."
    }

    foreach ($property in @(
        "TaploPath"
        "TaploVersion"
    )) {
        if ($state.PSObject.Properties.Name -notcontains $property) {
            $state | Add-Member -NotePropertyName $property -NotePropertyValue $null
        }
    }

    Invoke-Step -Name "Install and verify Taplo" -Action {
        $result = Install-WinDependTomlTaplo

        $state.TaploPath = $result.Path
        $state.TaploVersion = $result.Version
    } | Out-Null

    return $state
}

