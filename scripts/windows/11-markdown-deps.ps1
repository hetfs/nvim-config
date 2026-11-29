# Provision and verify Markdown tooling dependencies.
#
# This file is intended to be dot-sourced by bootstrap.ps1.
# Dot-sourcing defines functions only. It does not install anything.
#
# Explicit entry point:
#   Initialize-WinDependMarkdownDeps
#
# Tools:
#   - markdownlint-cli2
#   - markdown-toc
#
# Installation policy:
#   - Requires Node.js and npm from the shared dependency infrastructure.
#   - Installs missing tools globally through npm.
#   - Updates PATH only for the current PowerShell process.
#   - Does not modify persistent Windows environment variables.

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

$script:WinDependMarkdownTools = @(
    @{
        Name        = "markdownlint-cli2"
        Executable  = "markdownlint-cli2.cmd"
        Package     = "markdownlint-cli2"
        State       = "MarkdownLintCli2Path"
        Description = "Markdown linting"
    }
    @{
        Name        = "markdown-toc"
        Executable  = "markdown-toc.cmd"
        Package     = "@frat/markdown-toc"
        State       = "MarkdownTocPath"
        Description = "Markdown table of contents generation"
    }
)

# ---------------------------------------------------------------------------
# npm resolution
# ---------------------------------------------------------------------------

function Get-WinDependMarkdownNpm {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    # Prefer the npm executable already resolved by the Node module.
    if (
        $state.PSObject.Properties.Name -contains "NpmPath" -and
        -not [string]::IsNullOrWhiteSpace([string]$state.NpmPath) -and
        (Test-Path -LiteralPath $state.NpmPath -PathType Leaf)
    ) {
        return $state.NpmPath
    }

    $npm = Get-Application -Name "npm.cmd"

    if (-not $npm) {
        throw "npm.cmd was not found. Initialize the Node.js dependency module first."
    }

    return $npm
}

function Get-WinDependMarkdownNpmPrefix {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$NpmPath
    )

    $output = @(& $NpmPath config get prefix --global 2>&1)
    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0 -or $output.Count -eq 0) {
        throw "Unable to determine the npm global installation prefix. Output: $($output -join "`n")"
    }

    $prefix = ($output -join "").Trim()

    if ([string]::IsNullOrWhiteSpace($prefix)) {
        throw "npm returned an empty global installation prefix."
    }

    if (-not (Test-Path -LiteralPath $prefix -PathType Container)) {
        throw "The npm global installation prefix does not exist: $prefix"
    }

    return [System.IO.Path]::GetFullPath($prefix)
}

function Add-WinDependMarkdownNpmPrefixToPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Prefix
    )

    $normalizedPrefix = [System.IO.Path]::GetFullPath($Prefix)

    $pathEntries = @(
        $env:PATH -split [regex]::Escape([System.IO.Path]::PathSeparator)
    )

    foreach ($entry in $pathEntries) {
        if ([string]::IsNullOrWhiteSpace($entry)) {
            continue
        }

        try {
            $normalizedEntry = [System.IO.Path]::GetFullPath($entry)
        }
        catch {
            continue
        }

        if (
            $normalizedEntry.TrimEnd('\', '/') -ieq
            $normalizedPrefix.TrimEnd('\', '/')
        ) {
            return
        }
    }

    # Process-scoped PATH modification only.
    $env:PATH = "$normalizedPrefix$([System.IO.Path]::PathSeparator)$env:PATH"
}

# ---------------------------------------------------------------------------
# Tool discovery and verification
# ---------------------------------------------------------------------------

function Get-WinDependMarkdownTool {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Name
    )

    return Get-Application -Name $Name
}

function Test-WinDependMarkdownTool {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Name
    )

    $command = Get-WinDependMarkdownTool -Name $Name

    if (-not $command) {
        return $false
    }

    try {
        $null = & $command --version 2>&1
        $exitCode = $LASTEXITCODE

        return ($exitCode -eq 0)
    }
    catch {
        return $false
    }
}

# ---------------------------------------------------------------------------
# Installation
# ---------------------------------------------------------------------------

function Install-WinDependMarkdownTool {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Package,

        [Parameter(Mandatory)]
        [string]$NpmPath
    )

    Write-Status -Level INFO -Message "Installing npm package: $Package"

    & $NpmPath install --global $Package

    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0) {
        throw "npm installation failed for '$Package' with exit code $exitCode."
    }
}

# ---------------------------------------------------------------------------
# Individual tool initialization
# ---------------------------------------------------------------------------

function Initialize-WinDependMarkdownTool {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable]$Tool,

        [Parameter(Mandatory)]
        [string]$NpmPath,

        [Parameter(Mandatory)]
        [string]$NpmPrefix,

        [switch]$Update
    )

    $name = $Tool.Name
    $executable = $Tool.Executable
    $package = $Tool.Package

    $state = Get-WinDependState
    $stateProperty = $Tool.State

    if (-not (Test-WinDependMarkdownTool -Name $executable)) {
        Write-Status -Level INFO -Message "$name is missing."
    }
    elseif (-not $Update) {
        $command = Get-WinDependMarkdownTool -Name $executable
        $state.$stateProperty = $command

        Write-Status -Level OK -Message "$name is available: $command"
        return
    }

    Install-WinDependMarkdownTool `
        -Package $package `
        -NpmPath $NpmPath

    # Make npm's global executable directory available in this process.
    Add-WinDependMarkdownNpmPrefixToPath -Prefix $NpmPrefix

    $command = Get-WinDependMarkdownTool -Name $executable

    if (-not $command) {
        throw "Installation completed, but '$executable' could not be found."
    }

    if (-not (Test-WinDependMarkdownTool -Name $executable)) {
        throw "Installation completed, but '$name' failed its version check."
    }

    $state.$stateProperty = $command

    Write-Status -Level OK -Message "$name installed and verified."
    Write-Status -Level OK -Message "Executable: $command"
}

# ---------------------------------------------------------------------------
# Markdown dependency initialization
# ---------------------------------------------------------------------------

function Initialize-WinDependMarkdownDeps {
    [CmdletBinding()]
    param(
        [switch]$Update
    )

    $state = Get-WinDependState

    if (-not $state.Initialized) {
        throw "Core infrastructure has not been initialized. Run Initialize-WinDependCore first."
    }

    if (-not $IsWindows) {
        throw "Markdown dependency provisioning currently supports Windows only."
    }

    # Initialize state properties before accessing them.
    foreach ($propertyName in @(
        "MarkdownLintCli2Path"
        "MarkdownTocPath"
    )) {
        if (-not ($state.PSObject.Properties.Name -contains $propertyName)) {
            $state | Add-Member `
                -MemberType NoteProperty `
                -Name $propertyName `
                -Value $null
        }
    }

    # Resolve npm and its global prefix once for both tools.
    $npmPath = Get-WinDependMarkdownNpm
    $npmPrefix = Get-WinDependMarkdownNpmPrefix -NpmPath $npmPath

    Add-WinDependMarkdownNpmPrefixToPath -Prefix $npmPrefix

    Write-Status -Level INFO -Message "npm executable: $npmPath"
    Write-Status -Level INFO -Message "npm global prefix: $npmPrefix"

    foreach ($tool in $script:WinDependMarkdownTools) {
        $toolName = $tool.Name

        Invoke-Step -Name "Install and verify $toolName" -Action {
            Initialize-WinDependMarkdownTool `
                -Tool $tool `
                -NpmPath $npmPath `
                -NpmPrefix $npmPrefix `
                -Update:$Update
        } | Out-Null
    }

    return $state
}

