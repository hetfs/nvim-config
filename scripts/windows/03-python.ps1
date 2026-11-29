
# Provision and configure the Neovim Python provider.
#
# This file is intended to be dot-sourced by bootstrap.ps1.
# Dot-sourcing defines functions only. It does not install Python.
#
# Python interpreter installation and shared-state initialization are
# handled by 00-core.ps1.
#
# Explicit entry point:
#   Initialize-WinDependPython
#
# Requirements:
#   - Shared infrastructure from 00-core.ps1
#   - Python 3.14 or newer, installed and registered by the core
#   - Python package: pynvim

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------------------
# Python configuration
# ---------------------------------------------------------------------------

$script:WinDependPythonMinimumVersion = [version]"3.14.0"

# ---------------------------------------------------------------------------
# Shared state helpers
# ---------------------------------------------------------------------------

function Set-WinDependPythonStateProperty {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [AllowNull()]
        [object] $Value
    )

    $state = Get-WinDependState

    if ($null -eq $state) {
        throw "WinDepend shared state is unavailable."
    }

    $property = $state.PSObject.Properties[$Name]

    if ($null -eq $property) {
        Add-Member -InputObject $state `
            -MemberType NoteProperty `
            -Name $Name `
            -Value $Value
    }
    else {
        $property.Value = $Value
    }
}

function Get-WinDependPythonStateProperty {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [AllowNull()]
        [object] $DefaultValue = $null
    )

    $state = Get-WinDependState

    if ($null -eq $state) {
        return $DefaultValue
    }

    $property = $state.PSObject.Properties[$Name]

    if ($null -eq $property) {
        return $DefaultValue
    }

    return $property.Value
}

function Clear-WinDependPythonFailures {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if ($null -eq $state) {
        return
    }

    $failuresProperty = $state.PSObject.Properties["Failures"]

    if ($null -eq $failuresProperty -or $null -eq $failuresProperty.Value) {
        return
    }

    $pattern = '^(Python provider|Python dependency verification|Configure Neovim Python provider):'

    $remainingFailures = @(
        $state.Failures |
            Where-Object { $_ -notmatch $pattern }
    )

    $state.Failures.Clear()

    foreach ($failure in $remainingFailures) {
        $state.Failures.Add($failure)
    }

    $state.Failed = ($state.Failures.Count -gt 0)
}

function Update-WinDependPythonFailureState {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if ($null -eq $state) {
        return
    }

    $failuresProperty = $state.PSObject.Properties["Failures"]

    if ($null -eq $failuresProperty -or $null -eq $failuresProperty.Value) {
        $state.Failed = $false
        return
    }

    $state.Failed = ($state.Failures.Count -gt 0)
}

# ---------------------------------------------------------------------------
# Python process execution
# ---------------------------------------------------------------------------

function Invoke-WinDependPythonProcess {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string] $Executable,

        [string[]] $PrefixArguments = @(),

        [Parameter(Mandatory)]
        [string[]] $Arguments
    )

    if (-not (Test-Path -LiteralPath $Executable -PathType Leaf)) {
        throw "Python executable not found: $Executable"
    }

    $allArguments = @($PrefixArguments) + @($Arguments)

    $output = @(
        & $Executable @allArguments 2>&1
    )

    $exitCode = $LASTEXITCODE
    $outputText = ($output | Out-String).Trim()

    if ($exitCode -ne 0) {
        throw "Python command failed with exit code ${exitCode}. $outputText"
    }

    return $outputText
}

# ---------------------------------------------------------------------------
# Python interpreter validation
# ---------------------------------------------------------------------------

function Get-WinDependPythonRuntime {
    [CmdletBinding()]
    param()

    $pythonPath = Get-WinDependPythonStateProperty -Name "PythonPath"

    if ([string]::IsNullOrWhiteSpace([string]$pythonPath)) {
        throw "PythonPath is missing from shared state. Initialize Python in 00-core.ps1 before running the Python provider module."
    }

    if (-not (Test-Path -LiteralPath $pythonPath -PathType Leaf)) {
        throw "The Python executable recorded in shared state does not exist: $pythonPath"
    }

    $prefixArgs = @(
        Get-WinDependPythonStateProperty `
            -Name "PythonPrefixArgs" `
            -DefaultValue @()
    )

    $versionOutput = Invoke-WinDependPythonProcess `
        -Executable $pythonPath `
        -PrefixArguments $prefixArgs `
        -Arguments @(
            "-c",
            "import sys; print('.'.join(map(str, sys.version_info[:3])))"
        )

    try {
        $version = [version]$versionOutput.Trim()
    }
    catch {
        throw "Python returned an invalid version string: $versionOutput"
    }

    if ($version -lt $script:WinDependPythonMinimumVersion) {
        throw "Python $version does not meet the minimum requirement of $script:WinDependPythonMinimumVersion."
    }

    Set-WinDependPythonStateProperty `
        -Name "PythonVersion" `
        -Value $version.ToString()

    return @{
        Executable = $pythonPath
        PrefixArgs = $prefixArgs
        Version    = $version
    }
}

# ---------------------------------------------------------------------------
# Python provider initialization
# ---------------------------------------------------------------------------

function Initialize-WinDependPythonProvider {
    [CmdletBinding()]
    param()

    $runtime = Get-WinDependPythonRuntime

    $pythonPath = $runtime.Executable
    $prefixArgs = $runtime.PrefixArgs

    Write-Status -Level INFO -Message "Checking pip..."

    $pipOutput = $null

    try {
        $pipOutput = Invoke-WinDependPythonProcess `
            -Executable $pythonPath `
            -PrefixArguments $prefixArgs `
            -Arguments @(
                "-m",
                "pip",
                "--version"
            )
    }
    catch {
        Write-Status -Level WARN -Message "pip is unavailable. Bootstrapping pip..."

        Invoke-WinDependPythonProcess `
            -Executable $pythonPath `
            -PrefixArguments $prefixArgs `
            -Arguments @(
                "-m",
                "ensurepip",
                "--upgrade"
            ) |
            Out-Null

        $pipOutput = Invoke-WinDependPythonProcess `
            -Executable $pythonPath `
            -PrefixArguments $prefixArgs `
            -Arguments @(
                "-m",
                "pip",
                "--version"
            )
    }

    Set-WinDependPythonStateProperty `
        -Name "PipVersion" `
        -Value $pipOutput

    Write-Status -Level OK -Message "pip verified: $pipOutput"

    Write-Status -Level INFO -Message "Upgrading pip..."

    Invoke-WinDependPythonProcess `
        -Executable $pythonPath `
        -PrefixArguments $prefixArgs `
        -Arguments @(
            "-m",
            "pip",
            "install",
            "--upgrade",
            "pip"
        ) |
        Out-Null

    Write-Status -Level OK -Message "pip upgraded."

    Write-Status -Level INFO -Message "Installing pynvim..."

    Invoke-WinDependPythonProcess `
        -Executable $pythonPath `
        -PrefixArguments $prefixArgs `
        -Arguments @(
            "-m",
            "pip",
            "install",
            "--upgrade",
            "pynvim"
        ) |
        Out-Null

    Set-WinDependPythonStateProperty `
        -Name "PythonProviderPackage" `
        -Value "pynvim"

    Write-Status -Level OK -Message "pynvim installation completed."
}

# ---------------------------------------------------------------------------
# Python dependency verification
# ---------------------------------------------------------------------------

function Test-WinDependPythonDependencies {
    [CmdletBinding()]
    param()

    $runtime = Get-WinDependPythonRuntime

    $pythonPath = $runtime.Executable
    $prefixArgs = $runtime.PrefixArgs
    $version = $runtime.Version

    Write-Status -Level INFO -Message "Verifying Python version..."

    Write-Status -Level OK -Message "Python $version"

    Write-Status -Level INFO -Message "Verifying pip..."

    $pipOutput = Invoke-WinDependPythonProcess `
        -Executable $pythonPath `
        -PrefixArguments $prefixArgs `
        -Arguments @(
            "-m",
            "pip",
            "--version"
        )

    Set-WinDependPythonStateProperty `
        -Name "PipVersion" `
        -Value $pipOutput

    Write-Status -Level OK -Message $pipOutput

    Write-Status -Level INFO -Message "Verifying pynvim..."

    $providerOutput = Invoke-WinDependPythonProcess `
        -Executable $pythonPath `
        -PrefixArguments $prefixArgs `
        -Arguments @(
            "-c",
            "import importlib.metadata; import pynvim; print(importlib.metadata.version('pynvim'))"
        )

    if ([string]::IsNullOrWhiteSpace($providerOutput)) {
        throw "The pynvim package could not be verified."
    }

    Set-WinDependPythonStateProperty `
        -Name "PynvimVersion" `
        -Value $providerOutput

    Write-Status -Level OK -Message "pynvim $providerOutput"
}

# ---------------------------------------------------------------------------
# Public entry point
# ---------------------------------------------------------------------------

function Initialize-WinDependPython {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if ($null -eq $state -or -not $state.Initialized) {
        throw "Core infrastructure has not been initialized. Run Initialize-WinDependCore first."
    }

    Clear-WinDependPythonFailures

    Write-Host ""
    Write-Host "Python provider - Windows dependencies" -ForegroundColor White
    Write-Host ""

    Invoke-Step `
        -Name "Python provider" `
        -Action {
            Initialize-WinDependPythonProvider
        } |
        Out-Null

    Invoke-Step `
        -Name "Python dependency verification" `
        -Action {
            Test-WinDependPythonDependencies
        } |
        Out-Null

    Update-WinDependPythonFailureState

    return (Get-WinDependState)
}
