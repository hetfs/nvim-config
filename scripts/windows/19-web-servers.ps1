
# Install and verify web development language-server tooling.
#
# This file is intended to be dot-sourced by bootstrap.ps1.
# Dot-sourcing defines functions only. Installation runs through
# Initialize-WinDependWebServers.
#
# Tools:
#   - Tailwind CSS Language Server through mise
#
# Prerequisites:
#   - Windows
#   - PowerShell 7+
#   - mise
#   - Node.js
#
# Installation policy:
#   - Does not install mise, Node.js, or npm.
#   - Uses mise to manage the global npm package.
#   - Skips installation when the executable is already available.
#   - Refreshes mise shims after installation.
#   - Verifies the executable and installed npm package metadata.
#   - Does not invoke the language server with an unsupported --version argument.
#   - Does not install dependencies automatically during Neovim startup.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------------------
# Tool configuration
# ---------------------------------------------------------------------------

$script:WinDependWebServersPackage = 'npm:@tailwindcss/language-server'
$script:WinDependWebServersExecutable = 'tailwindcss-language-server'

# ---------------------------------------------------------------------------
# Shared state
# ---------------------------------------------------------------------------

function Get-WinDependWebServersState {
    $State = Get-WinDependState

    if ($null -eq $State) {
        throw 'Shared WinDepend state is unavailable. Initialize the core module first.'
    }

    return $State
}

function Initialize-WinDependWebServersState {
    $Properties = @{
        TailwindLanguageServerPath    = $null
        TailwindLanguageServerVersion = $null
    }

    $State = Get-WinDependWebServersState

    foreach ($Name in $Properties.Keys) {
        if ($null -eq $State.PSObject.Properties[$Name]) {
            $State | Add-Member `
                -MemberType NoteProperty `
                -Name $Name `
                -Value $Properties[$Name]
        }
    }
}

# ---------------------------------------------------------------------------
# Application discovery
# ---------------------------------------------------------------------------

function Get-WinDependWebServersApplication {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string[]]$Names
    )

    foreach ($Name in $Names) {
        $Application = Get-Application -Name $Name

        if ($Application) {
            return $Application
        }
    }

    return $null
}

function Get-WinDependWebServersMise {
    [CmdletBinding()]
    param()

    return Get-WinDependWebServersApplication -Names @(
        'mise.exe'
        'mise'
    )
}

function Get-WinDependWebServersNode {
    [CmdletBinding()]
    param()

    return Get-WinDependWebServersApplication -Names @(
        'node.exe'
        'node'
    )
}

function Get-WinDependWebServersLanguageServer {
    [CmdletBinding()]
    param()

    return Get-WinDependWebServersApplication -Names @(
        "$($script:WinDependWebServersExecutable).cmd"
        "$($script:WinDependWebServersExecutable).exe"
        $script:WinDependWebServersExecutable
    )
}

# ---------------------------------------------------------------------------
# Prerequisites
# ---------------------------------------------------------------------------

function Test-WinDependWebServersPrerequisites {
    [CmdletBinding()]
    param()

    if (-not $IsWindows) {
        throw 'Web tooling provisioning is supported only on Windows.'
    }

    if ($PSVersionTable.PSVersion.Major -lt 7) {
        throw 'PowerShell 7 or later is required.'
    }

    $MisePath = Get-WinDependWebServersMise
    $NodePath = Get-WinDependWebServersNode

    if (-not $MisePath) {
        throw 'mise was not found. Install mise and make it available on PATH.'
    }

    if (-not $NodePath) {
        throw 'Node.js was not found. Run the Node.js dependency module first.'
    }

    $MiseOutput = & $MisePath --version 2>&1
    $MiseExitCode = $LASTEXITCODE

    if ($MiseExitCode -ne 0) {
        throw "Unable to determine the mise version: $(($MiseOutput | Out-String).Trim())"
    }

    $NodeOutput = & $NodePath --version 2>&1
    $NodeExitCode = $LASTEXITCODE

    if ($NodeExitCode -ne 0) {
        throw "Unable to determine the Node.js version: $(($NodeOutput | Out-String).Trim())"
    }

    Write-Status -Level OK -Message "mise $(($MiseOutput | Out-String).Trim())"
    Write-Status -Level OK -Message "Node.js $(($NodeOutput | Out-String).Trim())"

    return [PSCustomObject]@{
        MisePath = $MisePath
        NodePath = $NodePath
    }
}

# ---------------------------------------------------------------------------
# Language server installation
# ---------------------------------------------------------------------------

function Install-WinDependWebServersLanguageServer {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$MisePath
    )

    Write-Status `
        -Level INFO `
        -Message "Installing $($script:WinDependWebServersPackage) through mise."

    $InstallOutput = & $MisePath use -g $script:WinDependWebServersPackage 2>&1
    $InstallExitCode = $LASTEXITCODE

    if ($InstallExitCode -ne 0) {
        $Output = ($InstallOutput | Out-String).Trim()

        throw @"
mise failed to install $($script:WinDependWebServersPackage).
Exit code: $InstallExitCode
$Output
"@
    }

    Write-Status `
        -Level OK `
        -Message "$($script:WinDependWebServersPackage) installed through mise."

    # Refresh mise executable shims.
    $ReshimOutput = & $MisePath reshim 2>&1
    $ReshimExitCode = $LASTEXITCODE

    if ($ReshimExitCode -ne 0) {
        $Output = ($ReshimOutput | Out-String).Trim()

        throw @"
mise reshim failed.
Exit code: $ReshimExitCode
$Output
"@
    }

    Write-Status -Level OK -Message 'mise shims refreshed.'

    $State = Get-WinDependWebServersState
    $State.InstalledAnyPackage = $true
}

# ---------------------------------------------------------------------------
# Language server verification
# ---------------------------------------------------------------------------

function Test-WinDependWebServersLanguageServer {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$MisePath
    )

    # Verify that the executable is available.
    $Executable = Get-WinDependWebServersLanguageServer

    if (-not $Executable) {
        throw 'Tailwind CSS Language Server executable was not found on PATH.'
    }

    # Resolve the mise-managed package installation.
    $InstallOutput = & $MisePath where $script:WinDependWebServersPackage 2>&1
    $InstallExitCode = $LASTEXITCODE

    if ($InstallExitCode -ne 0) {
        $Output = ($InstallOutput | Out-String).Trim()

        throw @"
Unable to locate the mise-managed Tailwind CSS Language Server installation.
Exit code: $InstallExitCode
$Output
"@
    }

    $InstallPath = ($InstallOutput | Select-Object -Last 1).ToString().Trim()

    if (
        [string]::IsNullOrWhiteSpace($InstallPath) -or
        -not (Test-Path -LiteralPath $InstallPath -PathType Container)
    ) {
        throw "Tailwind CSS Language Server installation directory was not found: $InstallPath"
    }

    # Locate the installed npm package metadata.
    $PackageMetadata = Get-ChildItem `
        -LiteralPath $InstallPath `
        -Filter 'package.json' `
        -File `
        -Recurse `
        -ErrorAction SilentlyContinue |
        Where-Object {
            $_.DirectoryName -match '[\\/]node_modules[\\/]@tailwindcss[\\/]language-server$'
        } |
        Select-Object -First 1

    if (-not $PackageMetadata) {
        throw "Tailwind CSS Language Server package.json was not found under: $InstallPath"
    }

    # Read the package version without launching the language server.
    try {
        $Package = Get-Content -LiteralPath $PackageMetadata.FullName -Raw |
            ConvertFrom-Json -ErrorAction Stop
    }
    catch {
        throw "Unable to read Tailwind CSS Language Server package metadata: $($_.Exception.Message)"
    }

    if ([string]::IsNullOrWhiteSpace($Package.version)) {
        throw 'Tailwind CSS Language Server package metadata contains no version.'
    }

    $Version = [string]$Package.version

    Write-Status -Level OK -Message "Tailwind CSS Language Server: $Version"
    Write-Status -Level INFO -Message "Executable: $Executable"

    return [PSCustomObject]@{
        Path    = $Executable
        Version = $Version
    }
}

# ---------------------------------------------------------------------------
# Module initialization
# ---------------------------------------------------------------------------

function Initialize-WinDependWebServers {
    [CmdletBinding()]
    param(
        [switch]$CheckOnly
    )

    $State = Get-WinDependWebServersState

    if (-not $State.Initialized) {
        throw 'Windows dependency core has not been initialized.'
    }

    if (-not $IsWindows) {
        throw 'Web tooling provisioning is supported only on Windows.'
    }

    Initialize-WinDependWebServersState

    Invoke-Step -Name 'Install and verify Tailwind CSS Language Server' -Action {
        $Prerequisites = Test-WinDependWebServersPrerequisites

        $Executable = Get-WinDependWebServersLanguageServer

        if (-not $Executable) {
            if ($CheckOnly) {
                throw 'Tailwind CSS Language Server is not installed.'
            }

            Install-WinDependWebServersLanguageServer `
                -MisePath $Prerequisites.MisePath
        }
        else {
            Write-Status `
                -Level INFO `
                -Message 'Tailwind CSS Language Server is already available.'
        }

        # Verify executable availability and installed package metadata.
        $Server = Test-WinDependWebServersLanguageServer `
            -MisePath $Prerequisites.MisePath

        $State.TailwindLanguageServerPath = $Server.Path
        $State.TailwindLanguageServerVersion = $Server.Version

        Write-Status `
            -Level OK `
            -Message 'Tailwind CSS Language Server is installed and verified.'
    } | Out-Null

    return $State
}
