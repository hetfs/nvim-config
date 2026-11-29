# Install and verify external YAML tooling.
#
# This file is intended to be dot-sourced by bootstrap.ps1.
# Dot-sourcing defines functions only. Installation runs through
# Initialize-WinDependYaml.
#
# Required tools:
#   - yaml-language-server 2.0.0
#   - Prettier 3.9.10
#
# Prerequisites:
#   - Node.js
#   - npm
#
# Installation policy:
#   - Installs tools globally through npm.
#   - Installs the exact versions declared below.
#   - Skips tools that already match the requested version.
#   - Updates tools that are missing or have a different version.

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------------------
# Tool configuration
# ---------------------------------------------------------------------------

$script:WinDependYamlTools = @(
    @{
        Name       = "yaml-language-server"
        Package    = "yaml-language-server"
        Version    = "2.0.0"
        Executable = "yaml-language-server.cmd"
        StatePath  = "YamlLanguageServerPath"
        StateVersion = "YamlLanguageServerVersion"
    }
    @{
        Name       = "Prettier"
        Package    = "prettier"
        Version    = "3.9.10"
        Executable = "prettier.cmd"
        StatePath  = "PrettierYamlPath"
        StateVersion = "PrettierYamlVersion"
    }
)

# ---------------------------------------------------------------------------
# Node.js and npm prerequisites
# ---------------------------------------------------------------------------

function Get-WinDependYamlApplication {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string[]]$Names
    )

    foreach ($name in $Names) {
        $application = Get-Application -Name $name

        if ($application) {
            return $application
        }
    }

    return $null
}

function Get-WinDependYamlNpm {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if (
        $state.PSObject.Properties.Name -contains "NpmPath" -and
        -not [string]::IsNullOrWhiteSpace([string]$state.NpmPath) -and
        (Test-Path -LiteralPath $state.NpmPath -PathType Leaf)
    ) {
        return $state.NpmPath
    }

    return Get-Application -Name "npm.cmd"
}

function Get-WinDependYamlNode {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if (
        $state.PSObject.Properties.Name -contains "NodePath" -and
        -not [string]::IsNullOrWhiteSpace([string]$state.NodePath) -and
        (Test-Path -LiteralPath $state.NodePath -PathType Leaf)
    ) {
        return $state.NodePath
    }

    return Get-Application -Name "node.exe"
}

function Test-WinDependYamlPrerequisites {
    [CmdletBinding()]
    param()

    $nodePath = Get-WinDependYamlNode
    $npmPath = Get-WinDependYamlNpm

    if (-not $nodePath) {
        throw "Node.js is not installed or is not available on PATH. Run the Node.js dependency module first."
    }

    if (-not $npmPath) {
        throw "npm is not installed or is not available on PATH. Run the Node.js dependency module first."
    }

    $nodeOutput = & $nodePath --version 2>&1
    $nodeExitCode = $LASTEXITCODE

    if ($nodeExitCode -ne 0) {
        throw "Unable to determine the Node.js version: $(($nodeOutput | Out-String).Trim())"
    }

    $npmOutput = & $npmPath --version 2>&1
    $npmExitCode = $LASTEXITCODE

    if ($npmExitCode -ne 0) {
        throw "Unable to determine the npm version: $(($npmOutput | Out-String).Trim())"
    }

    Write-Status -Level OK -Message "Node.js $(($nodeOutput | Out-String).Trim())"
    Write-Status -Level OK -Message "npm $(($npmOutput | Out-String).Trim())"

    return [PSCustomObject]@{
        NodePath = $nodePath
        NpmPath  = $npmPath
    }
}

# ---------------------------------------------------------------------------
# npm global installation directory
# ---------------------------------------------------------------------------

function Get-WinDependYamlNpmPrefix {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$NpmPath
    )

    $output = & $NpmPath prefix --global 2>&1
    $exitCode = $LASTEXITCODE
    $prefix = ($output | Out-String).Trim()

    if ($exitCode -ne 0 -or [string]::IsNullOrWhiteSpace($prefix)) {
        throw "Unable to determine npm's global installation directory. Output: $prefix"
    }

    if (-not (Test-Path -LiteralPath $prefix -PathType Container)) {
        throw "npm's global installation directory does not exist: $prefix"
    }

    return [System.IO.Path]::GetFullPath($prefix)
}

function Add-WinDependYamlNpmPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Prefix
    )

    $normalizedPrefix = [System.IO.Path]::GetFullPath($Prefix).TrimEnd("\")
    $pathSeparator = [System.IO.Path]::PathSeparator

    # Update persistent user PATH.
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")

    $userEntries = @(
        $userPath -split [regex]::Escape([string]$pathSeparator) |
            ForEach-Object { $_.Trim().Trim('"') } |
            Where-Object { $_ }
    )

    $alreadyInUserPath = $false

    foreach ($entry in $userEntries) {
        try {
            $normalizedEntry = [System.IO.Path]::GetFullPath(
                [Environment]::ExpandEnvironmentVariables($entry)
            ).TrimEnd("\")

            if ($normalizedEntry -ieq $normalizedPrefix) {
                $alreadyInUserPath = $true
                break
            }
        }
        catch {
            # Ignore malformed PATH entries.
        }
    }

    if (-not $alreadyInUserPath) {
        $newUserPath = (@($userEntries) + $normalizedPrefix) -join $pathSeparator

        [Environment]::SetEnvironmentVariable(
            "Path",
            $newUserPath,
            "User"
        )

        Write-Status -Level OK -Message "Added npm global directory to persistent user PATH."
    }

    # Update current process PATH.
    $processEntries = @(
        $env:PATH -split [regex]::Escape([string]$pathSeparator) |
            ForEach-Object { $_.Trim().Trim('"') } |
            Where-Object { $_ }
    )

    $alreadyInProcessPath = $false

    foreach ($entry in $processEntries) {
        try {
            $normalizedEntry = [System.IO.Path]::GetFullPath(
                [Environment]::ExpandEnvironmentVariables($entry)
            ).TrimEnd("\")

            if ($normalizedEntry -ieq $normalizedPrefix) {
                $alreadyInProcessPath = $true
                break
            }
        }
        catch {
            # Ignore malformed PATH entries.
        }
    }

    if (-not $alreadyInProcessPath) {
        $env:PATH = (@($normalizedPrefix) + $processEntries) -join $pathSeparator

        Write-Status -Level OK -Message "Added npm global directory to the current process PATH."
    }

    Write-Status -Level INFO -Message "npm global directory: $normalizedPrefix"
}

# ---------------------------------------------------------------------------
# npm package version discovery and installation
# ---------------------------------------------------------------------------

function Get-WinDependYamlToolVersion {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable]$Tool
    )

    $command = Get-WinDependYamlApplication -Names @(
        $Tool.Executable
        $Tool.Name
    )

    if (-not $command) {
        return $null
    }

    try {
        $output = & $command --version 2>&1
        $exitCode = $LASTEXITCODE

        if ($exitCode -ne 0) {
            return $null
        }

        return ($output | Out-String).Trim()
    }
    catch {
        return $null
    }
}

function Install-WinDependYamlNpmTool {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$NpmPath,

        [Parameter(Mandatory)]
        [hashtable]$Tool
    )

    $installedVersion = Get-WinDependYamlToolVersion -Tool $Tool

    if ($installedVersion -eq $Tool.Version) {
        Write-Status -Level OK -Message "$($Tool.Name) $installedVersion is already installed."
        return
    }

    if ($installedVersion) {
        Write-Status -Level INFO -Message "Updating $($Tool.Name): $installedVersion -> $($Tool.Version)."
    }
    else {
        Write-Status -Level INFO -Message "Installing $($Tool.Name) $($Tool.Version)."
    }

    $packageSpec = "$($Tool.Package)@$($Tool.Version)"

    $installOutput = & $NpmPath install --global $packageSpec 2>&1
    $installExitCode = $LASTEXITCODE

    if ($installExitCode -ne 0) {
        throw "npm failed to install $packageSpec (exit code $installExitCode).`n$(($installOutput | Out-String).Trim())"
    }

    $verifiedVersion = Get-WinDependYamlToolVersion -Tool $Tool

    if ($verifiedVersion -ne $Tool.Version) {
        throw "Verification failed for $($Tool.Name). Expected '$($Tool.Version)'; found '$verifiedVersion'."
    }

    Write-Status -Level OK -Message "$($Tool.Name) $verifiedVersion installed and verified."
}

# ---------------------------------------------------------------------------
# Executable verification
# ---------------------------------------------------------------------------

function Test-WinDependYamlTool {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable]$Tool
    )

    $command = Get-WinDependYamlApplication -Names @(
        $Tool.Executable
        $Tool.Name
    )

    if (-not $command) {
        throw "$($Tool.Name) executable was not found on PATH."
    }

    $version = Get-WinDependYamlToolVersion -Tool $Tool

    if ($version -ne $Tool.Version) {
        throw "$($Tool.Name) version mismatch. Expected '$($Tool.Version)'; found '$version'."
    }

    Write-Status -Level OK -Message "$($Tool.Name): $version"
    Write-Status -Level INFO -Message "Executable: $command"

    return [PSCustomObject]@{
        Path    = $command
        Version = $version
    }
}

# ---------------------------------------------------------------------------
# Module initialization
# ---------------------------------------------------------------------------

function Initialize-WinDependYaml {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if (-not $state.Initialized) {
        throw "Windows dependency core has not been initialized."
    }

    if (-not $IsWindows) {
        throw "YAML external tools provisioning is supported only on Windows."
    }

    foreach ($tool in $script:WinDependYamlTools) {
        foreach ($property in @($tool.StatePath, $tool.StateVersion)) {
            if ($state.PSObject.Properties.Name -notcontains $property) {
                $state | Add-Member -NotePropertyName $property -NotePropertyValue $null
            }
        }
    }

    Invoke-Step -Name "Install and verify YAML external tools" -Action {
        $prerequisites = Test-WinDependYamlPrerequisites

        $npmPrefix = Get-WinDependYamlNpmPrefix -NpmPath $prerequisites.NpmPath

        Add-WinDependYamlNpmPath -Prefix $npmPrefix

        foreach ($tool in $script:WinDependYamlTools) {
            Install-WinDependYamlNpmTool `
                -NpmPath $prerequisites.NpmPath `
                -Tool $tool

            $result = Test-WinDependYamlTool -Tool $tool

            $state.($tool.StatePath) = $result.Path
            $state.($tool.StateVersion) = $result.Version
        }

        Write-Status -Level OK -Message "YAML external tools are installed and verified."
    } | Out-Null

    return $state
}

