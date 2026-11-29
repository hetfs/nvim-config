# Install and verify SQL tooling.
#
# This file is intended to be dot-sourced by bootstrap.ps1.
# Dot-sourcing defines functions only. Installation runs through
# Initialize-WinDependSqlTools.
#
# Tools:
#   - SQL Formatter 15.9.0 through npm global
#   - SQLS 0.2.48 through go install
#
# Prerequisites:
#   - Windows
#   - PowerShell 7+
#   - Node.js and npm
#   - Go
#
# Installation policy:
#   - Does not install Node.js, npm, or Go.
#   - Skips tools that already match their pinned versions.
#   - Updates tools that are missing or have different versions.
#   - -Force reinstalls both pinned versions.
#   - Does not configure database connections.

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------------------
# Tool configuration
# ---------------------------------------------------------------------------

$script:WinDependSqlFormatterPackage = "sql-formatter"
$script:WinDependSqlFormatterVersion = "15.9.0"
$script:WinDependSqlFormatterExecutable = "sql-formatter.cmd"

$script:WinDependSqlsModule = "github.com/sqls-server/sqls"
$script:WinDependSqlsVersion = "0.2.48"
$script:WinDependSqlsPackage = "$($script:WinDependSqlsModule)@v$($script:WinDependSqlsVersion)"
$script:WinDependSqlsExecutable = "sqls.exe"

# ---------------------------------------------------------------------------
# Command discovery
# ---------------------------------------------------------------------------

function Get-WinDependSqlApplication {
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

# ---------------------------------------------------------------------------
# Prerequisites
# ---------------------------------------------------------------------------

function Get-WinDependSqlNode {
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

function Get-WinDependSqlNpm {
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

function Get-WinDependSqlGo {
    [CmdletBinding()]
    param()

    return Get-Application -Name "go.exe"
}

function Test-WinDependSqlPrerequisites {
    [CmdletBinding()]
    param()

    if (-not $IsWindows) {
        throw "SQL tooling provisioning is supported only on Windows."
    }

    if ($PSVersionTable.PSVersion.Major -lt 7) {
        throw "PowerShell 7 or later is required."
    }

    $nodePath = Get-WinDependSqlNode
    $npmPath = Get-WinDependSqlNpm
    $goPath = Get-WinDependSqlGo

    if (-not $nodePath) {
        throw "Node.js was not found. Run the Node.js dependency module first."
    }

    if (-not $npmPath) {
        throw "npm was not found. Run the Node.js dependency module first."
    }

    if (-not $goPath) {
        throw "Go was not found. Install Go and make it available on PATH."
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

    $goOutput = & $goPath version 2>&1
    $goExitCode = $LASTEXITCODE

    if ($goExitCode -ne 0) {
        throw "Unable to determine the Go version: $(($goOutput | Out-String).Trim())"
    }

    $goVersion = ($goOutput | Out-String).Trim()

    if ($goVersion -notmatch '^go version go\d+\.\d+') {
        throw "Unexpected Go version response: $goVersion"
    }

    Write-Status -Level OK -Message "PowerShell $($PSVersionTable.PSVersion)"
    Write-Status -Level OK -Message "Node.js $(($nodeOutput | Out-String).Trim())"
    Write-Status -Level OK -Message "npm $(($npmOutput | Out-String).Trim())"
    Write-Status -Level OK -Message $goVersion

    return [PSCustomObject]@{
        NodePath = $nodePath
        NpmPath  = $npmPath
        GoPath   = $goPath
    }
}

# ---------------------------------------------------------------------------
# PATH management
# ---------------------------------------------------------------------------

function Add-WinDependSqlPathEntry {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Directory,

        [Parameter(Mandatory)]
        [string]$Description
    )

    if (-not (Test-Path -LiteralPath $Directory -PathType Container)) {
        throw "Cannot add a missing directory to PATH: $Directory"
    }

    $normalizedDirectory = [System.IO.Path]::GetFullPath(
        $Directory
    ).TrimEnd("\")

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

            if ($normalizedEntry -ieq $normalizedDirectory) {
                $alreadyInUserPath = $true
                break
            }
        }
        catch {
            # Ignore malformed PATH entries.
        }
    }

    if (-not $alreadyInUserPath) {
        $newUserPath = (@($userEntries) + $normalizedDirectory) -join $pathSeparator

        [Environment]::SetEnvironmentVariable(
            "Path",
            $newUserPath,
            "User"
        )

        Write-Status -Level OK -Message "Added $Description to persistent user PATH."
    }
    else {
        Write-Status -Level INFO -Message "$Description is already in persistent user PATH."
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

            if ($normalizedEntry -ieq $normalizedDirectory) {
                $alreadyInProcessPath = $true
                break
            }
        }
        catch {
            # Ignore malformed PATH entries.
        }
    }

    if (-not $alreadyInProcessPath) {
        $env:PATH = (@($normalizedDirectory) + $processEntries) -join $pathSeparator

        Write-Status -Level OK -Message "Added $Description to the current process PATH."
    }
}

# ---------------------------------------------------------------------------
# npm global installation
# ---------------------------------------------------------------------------

function Get-WinDependSqlNpmPrefix {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$NpmPath
    )

    $output = & $NpmPath prefix --global 2>&1
    $exitCode = $LASTEXITCODE
    $prefix = ($output | Out-String).Trim()

    if ($exitCode -ne 0 -or [string]::IsNullOrWhiteSpace($prefix)) {
        throw "Unable to determine npm's global prefix. Output: $prefix"
    }

    if (-not (Test-Path -LiteralPath $prefix -PathType Container)) {
        throw "npm's global prefix directory does not exist: $prefix"
    }

    return [System.IO.Path]::GetFullPath($prefix)
}

function Test-WinDependSqlFormatterPackage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$NpmPath
    )

    $packageSpec = "$($script:WinDependSqlFormatterPackage)@$($script:WinDependSqlFormatterVersion)"

    $null = & $NpmPath list --global $packageSpec --depth=0 2>&1

    return ($LASTEXITCODE -eq 0)
}

function Install-WinDependSqlFormatter {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$NpmPath,

        [switch]$Force
    )

    $packageSpec = "$($script:WinDependSqlFormatterPackage)@$($script:WinDependSqlFormatterVersion)"

    if (
        -not $Force -and
        (Test-WinDependSqlFormatterPackage -NpmPath $NpmPath)
    ) {
        Write-Status -Level OK -Message "$packageSpec is already installed."
        return
    }

    if ($Force) {
        Write-Status -Level INFO -Message "Force requested; reinstalling $packageSpec."
    }
    else {
        Write-Status -Level INFO -Message "Installing or updating $packageSpec."
    }

    $installOutput = & $NpmPath install --global $packageSpec 2>&1
    $installExitCode = $LASTEXITCODE

    if ($installExitCode -ne 0) {
        throw "npm failed to install $packageSpec (exit code $installExitCode).`n$(($installOutput | Out-String).Trim())"
    }

    if (-not (Test-WinDependSqlFormatterPackage -NpmPath $NpmPath)) {
        throw "npm did not report the expected global package version: $packageSpec."
    }

    Write-Status -Level OK -Message "Installed and verified $packageSpec."
}

function Test-WinDependSqlFormatter {
    [CmdletBinding()]
    param()

    $command = Get-WinDependSqlApplication -Names @(
        $script:WinDependSqlFormatterExecutable
        "sql-formatter"
    )

    if (-not $command) {
        throw "SQL Formatter executable was not found on PATH."
    }

    $output = & $command --version 2>&1
    $exitCode = $LASTEXITCODE
    $actualVersion = ($output | Out-String).Trim()

    if ($exitCode -ne 0) {
        throw "Unable to execute SQL Formatter --version: $actualVersion"
    }

    if ($actualVersion -ne $script:WinDependSqlFormatterVersion) {
        throw "SQL Formatter version mismatch. Expected $($script:WinDependSqlFormatterVersion), received '$actualVersion'."
    }

    Write-Status -Level OK -Message "SQL Formatter version: $actualVersion"
    Write-Status -Level INFO -Message "SQL Formatter executable: $command"

    return [PSCustomObject]@{
        Path    = $command
        Version = $actualVersion
    }
}

# ---------------------------------------------------------------------------
# Go binary directory and SQLS installation
# ---------------------------------------------------------------------------

function Get-WinDependSqlGoBin {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$GoPath
    )

    $gobinOutput = & $GoPath env GOBIN 2>&1
    $gobinExitCode = $LASTEXITCODE

    if ($gobinExitCode -ne 0) {
        throw "Unable to determine GOBIN: $(($gobinOutput | Out-String).Trim())"
    }

    $gobin = ($gobinOutput | Out-String).Trim()

    if (-not [string]::IsNullOrWhiteSpace($gobin)) {
        return [System.IO.Path]::GetFullPath($gobin)
    }

    $gopathOutput = & $GoPath env GOPATH 2>&1
    $gopathExitCode = $LASTEXITCODE

    if ($gopathExitCode -ne 0) {
        throw "Unable to determine GOPATH: $(($gopathOutput | Out-String).Trim())"
    }

    $gopath = ($gopathOutput | Out-String).Trim()

    if ([string]::IsNullOrWhiteSpace($gopath)) {
        throw "Go returned an empty GOPATH."
    }

    $firstGopath = ($gopath -split [regex]::Escape([string][System.IO.Path]::PathSeparator) |
        Select-Object -First 1).Trim()

    if ([string]::IsNullOrWhiteSpace($firstGopath)) {
        throw "Go returned an invalid GOPATH."
    }

    return [System.IO.Path]::GetFullPath(
        (Join-Path $firstGopath "bin")
    )
}

function Get-WinDependSqlsVersion {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Executable
    )

    if (-not (Test-Path -LiteralPath $Executable -PathType Leaf)) {
        return $null
    }

    $output = & $Executable --version 2>&1
    $exitCode = $LASTEXITCODE
    $versionOutput = ($output | Out-String).Trim()

    if ($exitCode -ne 0) {
        throw "SQLS executable failed its version check: $versionOutput"
    }

    if ($versionOutput -notmatch '(?i)\bv?(\d+\.\d+\.\d+)\b') {
        throw "Could not parse the SQLS version response: $versionOutput"
    }

    return $Matches[1]
}

function Test-WinDependSqlsVersion {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Executable
    )

    $version = Get-WinDependSqlsVersion -Executable $Executable

    if (-not $version) {
        throw "SQLS executable was not found: $Executable"
    }

    if ($version -ne $script:WinDependSqlsVersion) {
        throw "SQLS version mismatch. Expected $($script:WinDependSqlsVersion), received $version."
    }

    Write-Status -Level OK -Message "SQLS version: $version"

    return $version
}

function Install-WinDependSqls {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$GoPath,

        [Parameter(Mandatory)]
        [string]$Executable,

        [switch]$Force
    )

    $installedVersion = Get-WinDependSqlsVersion -Executable $Executable

    if (
        $installedVersion -eq $script:WinDependSqlsVersion -and
        -not $Force
    ) {
        Write-Status -Level OK -Message "SQLS $($script:WinDependSqlsVersion) is already installed."
        return
    }

    if ($installedVersion) {
        Write-Status -Level INFO -Message "Updating SQLS $installedVersion to $($script:WinDependSqlsVersion)."
    }
    elseif ($Force) {
        Write-Status -Level INFO -Message "Force requested; reinstalling SQLS $($script:WinDependSqlsVersion)."
    }
    else {
        Write-Status -Level INFO -Message "Installing SQLS $($script:WinDependSqlsVersion)."
    }

    $installOutput = & $GoPath install $script:WinDependSqlsPackage 2>&1
    $installExitCode = $LASTEXITCODE

    if ($installExitCode -ne 0) {
        throw "Go failed to install $($script:WinDependSqlsPackage) (exit code $installExitCode).`n$(($installOutput | Out-String).Trim())"
    }

    $null = Test-WinDependSqlsVersion -Executable $Executable

    Write-Status -Level OK -Message "SQLS $($script:WinDependSqlsVersion) installed and verified."
}

function Test-WinDependSqlsCommand {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$ExpectedPath
    )

    $command = Get-WinDependSqlApplication -Names @(
        $script:WinDependSqlsExecutable
        "sqls"
    )

    if (-not $command) {
        throw "SQLS is installed, but its executable is not discoverable on PATH."
    }

    $actualPath = [System.IO.Path]::GetFullPath($command)
    $expected = [System.IO.Path]::GetFullPath($ExpectedPath)

    if (-not [string]::Equals(
        $actualPath,
        $expected,
        [StringComparison]::OrdinalIgnoreCase
    )) {
        throw "SQLS resolves to an unexpected executable. Expected '$expected', received '$actualPath'."
    }

    Write-Status -Level OK -Message "SQLS command resolves correctly: $actualPath"

    return $actualPath
}

# ---------------------------------------------------------------------------
# Module initialization
# ---------------------------------------------------------------------------

function Initialize-WinDependSqlTools {
    [CmdletBinding()]
    param(
        [switch]$Force
    )

    $state = Get-WinDependState

    if (-not $state.Initialized) {
        throw "Windows dependency core has not been initialized."
    }

    if (-not $IsWindows) {
        throw "SQL tooling provisioning is supported only on Windows."
    }

    foreach ($property in @(
        "SqlFormatterPath"
        "SqlFormatterVersion"
        "SqlsPath"
        "SqlsVersion"
    )) {
        if ($state.PSObject.Properties.Name -notcontains $property) {
            $state | Add-Member -NotePropertyName $property -NotePropertyValue $null
        }
    }

    Invoke-Step -Name "Install and verify SQL Formatter and SQLS" -Action {
        $prerequisites = Test-WinDependSqlPrerequisites

        # npm global tool.
        $npmPrefix = Get-WinDependSqlNpmPrefix -NpmPath $prerequisites.NpmPath

        Add-WinDependSqlPathEntry `
            -Directory $npmPrefix `
            -Description "npm global directory"

        Install-WinDependSqlFormatter `
            -NpmPath $prerequisites.NpmPath `
            -Force:$Force

        $formatter = Test-WinDependSqlFormatter

        $state.SqlFormatterPath = $formatter.Path
        $state.SqlFormatterVersion = $formatter.Version

        # Go-installed tool.
        $goBin = Get-WinDependSqlGoBin -GoPath $prerequisites.GoPath

        if (-not (Test-Path -LiteralPath $goBin -PathType Container)) {
            New-Item -ItemType Directory -Path $goBin -Force |
                Out-Null
        }

        Add-WinDependSqlPathEntry `
            -Directory $goBin `
            -Description "Go binary directory"

        $sqlsPath = Join-Path $goBin $script:WinDependSqlsExecutable

        Install-WinDependSqls `
            -GoPath $prerequisites.GoPath `
            -Executable $sqlsPath `
            -Force:$Force

        $null = Test-WinDependSqlsVersion -Executable $sqlsPath

        $resolvedSqlsPath = Test-WinDependSqlsCommand -ExpectedPath $sqlsPath

        $state.SqlsPath = $resolvedSqlsPath
        $state.SqlsVersion = $script:WinDependSqlsVersion

        Write-Status -Level OK -Message "SQL Formatter and SQLS are installed and verified."
    } | Out-Null

    return $state
}

