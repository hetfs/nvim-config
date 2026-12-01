# Provision all Windows dependencies for the Neovim configuration.
#
# Usage:
#   .\scripts\windows\bootstrap.ps1
#
# Each module is dot-sourced to define its functions.
# Initialization is then performed in numerical dependency order.
#
# Requirements:
#   - Windows
#   - PowerShell 7+
#   - WinGet
#
# Policy:
#   - Core infrastructure is initialized first.
#   - All dependency modules are validated before loading.
#   - All dependency modules are loaded before initialization begins.
#   - Module initialization continues after individual failures.
#   - Failures are collected in shared dependency state.
#   - The script exits with code 1 if any dependency fails.

[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$WindowsDirectory = $PSScriptRoot

# ---------------------------------------------------------------------------
# Load and initialize shared infrastructure
# ---------------------------------------------------------------------------

$CoreModule = Join-Path $WindowsDirectory '00-core.ps1'

if (-not (Test-Path -LiteralPath $CoreModule -PathType Leaf)) {
    throw "Core module not found: $CoreModule"
}

. $CoreModule

Initialize-WinDependCore | Out-Null

# ---------------------------------------------------------------------------
# Define dependency modules and initialization order
# ---------------------------------------------------------------------------

$Modules = @(
    @{
        File     = '01-neovim.ps1'
        Function = 'Initialize-WinDependNeovim'
    }
    @{
        File     = '02-node.ps1'
        Function = 'Initialize-WinDependNode'
    }
    @{
        File     = '03-python.ps1'
        Function = 'Initialize-WinDependPython'
    }
    @{
        File     = '04-navigation.ps1'
        Function = 'Initialize-WinDependNavigation'
    }
    @{
        File     = '05-search.ps1'
        Function = 'Initialize-WinDependSearch'
    }
    @{
        File     = '06-compiler.ps1'
        Function = 'Initialize-WinDependCompiler'
    }
    @{
        File     = '07-treesitter.ps1'
        Function = 'Initialize-WinDependTreesitter'
    }
    @{
        File     = '08-lua-tools.ps1'
        Function = 'Initialize-WinDependLuaTools'
    }
    @{
        File     = '09-bash.ps1'
        Function = 'Initialize-WinDependBash'
    }
    @{
        File     = '10-powershell.ps1'
        Function = 'Initialize-WinDependPowerShell'
    }
    @{
        File     = '11-markdown-deps.ps1'
        Function = 'Initialize-WinDependMarkdownDeps'
    }
    @{
        File     = '12-mdx.ps1'
        Function = 'Initialize-WinDependMdx'
    }
    @{
        File     = '13-jq-lsp.ps1'
        Function = 'Initialize-WinDependJqLsp'
    }
    @{
        File     = '14-json.ps1'
        Function = 'Initialize-WinDependJson'
    }
    @{
        File     = '15-toml.ps1'
        Function = 'Initialize-WinDependToml'
    }
    @{
        File     = '16-yaml.ps1'
        Function = 'Initialize-WinDependYaml'
    }
    @{
        File     = '17-sql-tools.ps1'
        Function = 'Initialize-WinDependSqlTools'
    }
    @{
        File     = '18-external.ps1'
        Function = 'Initialize-WinDependExternal'
    }
    @{
        File     = '19-web-servers.ps1'
        Function = 'Initialize-WinDependWebServers'
    })

# ---------------------------------------------------------------------------
# Validate module definitions
# ---------------------------------------------------------------------------

$SeenFiles = @{}
$SeenFunctions = @{}

foreach ($Module in $Modules) {
    if ([string]::IsNullOrWhiteSpace($Module.File)) {
        throw 'A dependency module has an empty filename.'
    }

    if ([string]::IsNullOrWhiteSpace($Module.Function)) {
        throw "The initialization function for '$($Module.File)' is empty."
    }

    if ($SeenFiles.ContainsKey($Module.File)) {
        throw "Duplicate dependency module entry: $($Module.File)"
    }

    if ($SeenFunctions.ContainsKey($Module.Function)) {
        throw "Duplicate initialization function entry: $($Module.Function)"
    }

    $SeenFiles[$Module.File] = $true
    $SeenFunctions[$Module.Function] = $true
}

# ---------------------------------------------------------------------------
# Validate all module files before loading any of them
# ---------------------------------------------------------------------------

foreach ($Module in $Modules) {
    $ModulePath = Join-Path $WindowsDirectory $Module.File

    if (-not (Test-Path -LiteralPath $ModulePath -PathType Leaf)) {
        throw "Dependency module not found: $ModulePath"
    }
}

# ---------------------------------------------------------------------------
# Dot-source all dependency modules
# ---------------------------------------------------------------------------

Write-Status -Level INFO -Message 'Loading Windows dependency modules.'

foreach ($Module in $Modules) {
    $ModulePath = Join-Path $WindowsDirectory $Module.File

    try {
        . $ModulePath

        Write-Status -Level OK -Message "Loaded $($Module.File)."
    }
    catch {
        throw "Failed to load dependency module '$($Module.File)': $($_.Exception.Message)"
    }
}

# ---------------------------------------------------------------------------
# Validate initialization functions
# ---------------------------------------------------------------------------

foreach ($Module in $Modules) {
    $FunctionName = $Module.Function

    $Command = Get-Command `
        -Name $FunctionName `
        -CommandType Function `
        -ErrorAction SilentlyContinue

    if (-not $Command) {
        throw "Initialization function '$FunctionName' was not found after loading '$($Module.File)'."
    }
}

# ---------------------------------------------------------------------------
# Initialize all dependency modules
# ---------------------------------------------------------------------------

Write-Status -Level INFO -Message 'Initializing Windows dependencies.'

foreach ($Module in $Modules) {
    $FunctionName = $Module.Function

    try {
        Write-Status -Level INFO -Message "Initializing $($Module.File)."

        & $FunctionName | Out-Null
    }
    catch {
        $State = Get-WinDependState
        $Message = "${FunctionName}: $($_.Exception.Message)"

        if ($State.Failures -notcontains $Message) {
            $State.Failures.Add($Message)
        }

        $State.Failed = $true

        Write-Status -Level ERROR -Message $Message
    }
}

# ---------------------------------------------------------------------------
# Final report
# ---------------------------------------------------------------------------

$FinalState = Get-WinDependState

Write-Host ''
Write-Host '=== WINDOWS DEPENDENCY SUMMARY ===' -ForegroundColor Cyan

$FinalState | Format-List

if ($FinalState.Failed) {
    Write-Status -Level ERROR -Message 'Dependency provisioning completed with failures.'
    exit 1
}

Write-Status -Level OK -Message 'All Windows dependencies are initialized successfully.'
exit 0

