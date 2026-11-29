# Install and verify external JSON tooling.
#
# This file is intended to be dot-sourced by bootstrap.ps1.
# Dot-sourcing defines functions only. Installation runs through
# Initialize-WinDependJson.
#
# Tools:
#   - Prettier: JSON, JSONC, and JSON5 formatting
#   - vscode-langservers-extracted: JSON and JSONC language server
#
# Requirements:
#   - Node.js
#   - npm

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$script:WinDependJsonTools = @(
    @{
        Name     = "Prettier"
        Package  = "prettier"
        Version  = "3.9.10"
        Commands = @("prettier.cmd", "prettier")
        State    = "PrettierPath"
    }
    @{
        Name     = "VS Code JSON language server"
        Package  = "vscode-langservers-extracted"
        Version  = "4.10.0"
        Commands = @("vscode-json-language-server.cmd", "vscode-json-language-server")
        State    = "JsonLanguageServerPath"
    }
)

function Get-WinDependJsonNpm {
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

function Get-WinDependJsonNode {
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

function Test-WinDependJsonPrerequisites {
    [CmdletBinding()]
    param()

    $nodePath = Get-WinDependJsonNode
    $npmPath = Get-WinDependJsonNpm

    if (-not $nodePath) {
        throw "node.exe is not available. Run the Node.js dependency module first."
    }

    if (-not $npmPath) {
        throw "npm.cmd is not available. Run the Node.js dependency module first."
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

function Get-WinDependJsonNpmPrefix {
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

function Add-WinDependJsonNpmPath {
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
    else {
        Write-Status -Level OK -Message "npm global directory is already in persistent user PATH."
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

function Test-WinDependJsonNpmPackage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$NpmPath,

        [Parameter(Mandatory)]
        [string]$Package,

        [Parameter(Mandatory)]
        [string]$Version
    )

    $null = & $NpmPath list --global "$Package@$Version" --depth=0 2>&1

    return ($LASTEXITCODE -eq 0)
}

function Install-WinDependJsonNpmPackage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$NpmPath,

        [Parameter(Mandatory)]
        [hashtable]$Tool
    )

    $packageSpec = "$($Tool.Package)@$($Tool.Version)"

    if (
        Test-WinDependJsonNpmPackage `
            -NpmPath $NpmPath `
            -Package $Tool.Package `
            -Version $Tool.Version
    ) {
        Write-Status -Level OK -Message "$($Tool.Name) $($Tool.Version) is already installed."
        return
    }

    Write-Status -Level INFO -Message "Installing $packageSpec globally."

    $installOutput = & $NpmPath install --global $packageSpec 2>&1
    $installExitCode = $LASTEXITCODE

    if ($installExitCode -ne 0) {
        throw "npm failed to install $packageSpec (exit code $installExitCode).`n$(($installOutput | Out-String).Trim())"
    }

    if (
        -not (
            Test-WinDependJsonNpmPackage `
                -NpmPath $NpmPath `
                -Package $Tool.Package `
                -Version $Tool.Version
        )
    ) {
        throw "Package verification failed for $packageSpec after installation."
    }

    Write-Status -Level OK -Message "$($Tool.Name) $($Tool.Version) installed and verified."
}

function Get-WinDependJsonCommand {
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

function Test-WinDependJsonToolCommands {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable]$Tool,

        [Parameter(Mandatory)]
        [string]$NpmPrefix
    )

    $command = Get-WinDependJsonCommand -Names $Tool.Commands

    if (-not $command) {
        throw @"
Required command for '$($Tool.Name)' was not found on PATH.

Expected npm global executable directory:
$NpmPrefix

Confirm that this directory is on PATH and that the package was installed.
"@
    }

    Write-Status -Level OK -Message "$($Tool.Name) command verified: $command"

    return $command
}

function Test-WinDependJsonPrettierVersion {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$ExecutablePath,

        [Parameter(Mandatory)]
        [string]$ExpectedVersion
    )

    $output = & $ExecutablePath --version 2>&1
    $exitCode = $LASTEXITCODE
    $actualVersion = ($output | Out-String).Trim()

    if ($exitCode -ne 0) {
        throw "Unable to execute Prettier: $actualVersion"
    }

    if ($actualVersion -ne $ExpectedVersion) {
        throw "Prettier version mismatch. Expected $ExpectedVersion, received $actualVersion."
    }

    Write-Status -Level OK -Message "Prettier executable reports version $actualVersion."
}

function Initialize-WinDependJson {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if (-not $state.Initialized) {
        throw "Windows dependency core has not been initialized."
    }

    if (-not $IsWindows) {
        throw "JSON external tools provisioning is supported only on Windows."
    }

    foreach ($property in @(
        "PrettierPath"
        "JsonLanguageServerPath"
    )) {
        if ($state.PSObject.Properties.Name -notcontains $property) {
            $state | Add-Member -NotePropertyName $property -NotePropertyValue $null
        }
    }

    Invoke-Step -Name "Install and verify JSON external tools" -Action {
        $prerequisites = Test-WinDependJsonPrerequisites

        $npmPrefix = Get-WinDependJsonNpmPrefix -NpmPath $prerequisites.NpmPath

        Add-WinDependJsonNpmPath -Prefix $npmPrefix

        foreach ($tool in $script:WinDependJsonTools) {
            Install-WinDependJsonNpmPackage `
                -NpmPath $prerequisites.NpmPath `
                -Tool $tool

            $command = Test-WinDependJsonToolCommands `
                -Tool $tool `
                -NpmPrefix $npmPrefix

            $state.($tool.State) = $command
        }

        Test-WinDependJsonPrettierVersion `
            -ExecutablePath $state.PrettierPath `
            -ExpectedVersion "3.9.10"

        Write-Status -Level OK -Message "JSON external tools are installed and verified."
    } | Out-Null

    return $state
}

