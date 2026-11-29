# Install external dependencies for Neovim Shell language support.
#
# Module:
#   scripts/windows/win-bash.ps1
#
# This file is intended to be dot-sourced by bootstrap.ps1.
# Dot-sourcing defines functions only. It does not install anything.
#
# Entry point:
#   Initialize-WinDependBash
#
# Requirements:
#   - Shared infrastructure from 00-core.ps1
#
# Dependencies:
#   - Git for Windows (Bash runtime)
#   - Node.js and npm (Bash Language Server)
#   - Bash Language Server
#   - ShellCheck
#   - shfmt
#
# Installation sources:
#   - Git for Windows: WinGet
#   - Node.js LTS: WinGet (only when npm is missing)
#   - Bash Language Server: npm
#   - ShellCheck: WinGet
#   - shfmt: WinGet
#
# Environment changes:
#   - PATH changes are process-scoped.
#   - No persistent Windows environment variables are modified.
#
# No Neovim plugins or Mason packages are installed.
#
# Shared core functions:
#   Get-WinDependState
#   Get-Application
#   Invoke-WingetInstall
#   Update-ProcessPath
#   Invoke-Step
#   Write-Status

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------------------
# Shared state
# ---------------------------------------------------------------------------

function Set-WinDependBashStateProperty {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [AllowNull()]
        [object]$Value
    )

    $state = Get-WinDependState

    if ($null -eq $state) {
        throw 'WinDepend shared state is unavailable.'
    }

    $property = $state.PSObject.Properties[$Name]

    if ($null -eq $property) {
        $state | Add-Member `
            -MemberType NoteProperty `
            -Name $Name `
            -Value $Value
    }
    else {
        $property.Value = $Value
    }
}

function Clear-WinDependBashFailures {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if ($null -eq $state) {
        throw 'WinDepend shared state is unavailable.'
    }

    if ($null -eq $state.Failures) {
        throw 'WinDepend failure collection is unavailable.'
    }

    # Remove only failures belonging to this module.
    # Failures from other modules remain untouched.
    $bashFailurePattern = '^(Git for Windows Bash|Bash Language Server|ShellCheck and shfmt|Shell dependency verification):'

    $remainingFailures = @(
        $state.Failures | Where-Object {
            $_ -notmatch $bashFailurePattern
        }
    )

    $state.Failures.Clear()

    foreach ($failure in $remainingFailures) {
        $state.Failures.Add($failure)
    }

    $state.Failed = ($state.Failures.Count -gt 0)
}

function Update-WinDependBashFailureState {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if ($null -eq $state) {
        throw 'WinDepend shared state is unavailable.'
    }

    $state.Failed = ($state.Failures.Count -gt 0)
}

# ---------------------------------------------------------------------------
# Status reporting
# ---------------------------------------------------------------------------

function Write-WinDependBashStatus {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('INFO', 'OK', 'WARN', 'ERROR')]
        [string]$Level,

        [Parameter(Mandatory)]
        [string]$Message
    )

    Write-Status -Level $Level -Message $Message
}

# ---------------------------------------------------------------------------
# Process PATH
# ---------------------------------------------------------------------------

function Add-WinDependBashProcessPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
        throw "PATH directory does not exist: $Path"
    }

    $normalizedPath = [IO.Path]::GetFullPath($Path).TrimEnd(
        [IO.Path]::DirectorySeparatorChar,
        [IO.Path]::AltDirectorySeparatorChar
    )

    $entries = @(
        $env:Path -split [regex]::Escape([IO.Path]::PathSeparator) |
            Where-Object {
                -not [string]::IsNullOrWhiteSpace($_)
            }
    )

    $remainingEntries = @(
        $entries | Where-Object {
            $entry = $_.Trim().Trim('"')

            try {
                $normalizedEntry = [IO.Path]::GetFullPath($entry).TrimEnd(
                    [IO.Path]::DirectorySeparatorChar,
                    [IO.Path]::AltDirectorySeparatorChar
                )

                -not [string]::Equals(
                    $normalizedEntry,
                    $normalizedPath,
                    [StringComparison]::OrdinalIgnoreCase
                )
            }
            catch {
                # Preserve unrelated PATH entries that cannot be normalized.
                $true
            }
        }
    )

    # Put the requested directory first without duplicating it.
    $env:Path = (@($normalizedPath) + $remainingEntries) -join [IO.Path]::PathSeparator
}

# ---------------------------------------------------------------------------
# Command discovery
# ---------------------------------------------------------------------------

function Get-WinDependBashCommand {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Name
    )

    $command = Get-Command `
        -Name $Name `
        -CommandType Application `
        -ErrorAction SilentlyContinue |
        Select-Object -First 1

    if ($null -eq $command) {
        return $null
    }

    if (-not [string]::IsNullOrWhiteSpace($command.Source)) {
        return $command.Source
    }

    if (-not [string]::IsNullOrWhiteSpace($command.Path)) {
        return $command.Path
    }

    return $null
}

function Get-WinDependBashRuntime {
    [CmdletBinding()]
    param()

    $candidates = @(
        (Join-Path $env:ProgramFiles 'Git\bin\bash.exe')
        (Join-Path $env:LOCALAPPDATA 'Programs\Git\bin\bash.exe')
    )

    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate -PathType Leaf) {
            return $candidate
        }
    }

    return Get-WinDependBashCommand -Name 'bash.exe'
}

# ---------------------------------------------------------------------------
# Native command verification
# ---------------------------------------------------------------------------

function Get-WinDependBashCommandVersion {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Path,

        [Parameter()]
        [string[]]$ArgumentList = @()
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Executable was not found: $Path"
    }

    $output = @(& $Path @ArgumentList 2>&1)
    $exitCode = $LASTEXITCODE

    $versionText = ($output | ForEach-Object {
        [string]$_
    }) -join "`n"

    if ($exitCode -ne 0) {
        throw "Command failed with exit code ${exitCode}. Executable: $Path. Output: $versionText"
    }

    if ([string]::IsNullOrWhiteSpace($versionText)) {
        throw "Command returned no version information: $Path"
    }

    return $versionText.Trim()
}

# ---------------------------------------------------------------------------
# WinGet installation
# ---------------------------------------------------------------------------

function Install-WinDependBashPackage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        [string]$PackageId
    )

    Write-WinDependBashStatus `
        -Level INFO `
        -Message "Installing $Name through WinGet..."

    Invoke-WingetInstall -PackageId $PackageId

    Update-ProcessPath
}

# ---------------------------------------------------------------------------
# Git for Windows / Bash
# ---------------------------------------------------------------------------

function Initialize-WinDependBashRuntime {
    [CmdletBinding()]
    param()

    Write-WinDependBashStatus `
        -Level INFO `
        -Message 'Checking Git for Windows Bash...'

    $bashPath = Get-WinDependBashRuntime

    if ([string]::IsNullOrWhiteSpace($bashPath)) {
        Install-WinDependBashPackage `
            -Name 'Git for Windows' `
            -PackageId 'Git.Git'

        $bashPath = Get-WinDependBashRuntime
    }

    if ([string]::IsNullOrWhiteSpace($bashPath)) {
        throw 'Git Bash was not found after installation.'
    }

    $bashDirectory = Split-Path -Parent $bashPath

    Add-WinDependBashProcessPath -Path $bashDirectory

    # Verify the Bash runtime.
    $bashVersion = Get-WinDependBashCommandVersion `
        -Path $bashPath `
        -ArgumentList @('--version')

    $bashVersionLine = ($bashVersion -split "`n")[0]

    Set-WinDependBashStateProperty `
        -Name 'BashPath' `
        -Value $bashPath

    Write-WinDependBashStatus `
        -Level OK `
        -Message "Git Bash verified: $bashVersionLine"

    Write-WinDependBashStatus `
        -Level OK `
        -Message "Executable: $bashPath"
}

# ---------------------------------------------------------------------------
# Node.js / npm
# ---------------------------------------------------------------------------

function Get-WinDependBashNpm {
    [CmdletBinding()]
    param()

    $npmPath = Get-WinDependBashCommand -Name 'npm.cmd'

    if ([string]::IsNullOrWhiteSpace($npmPath)) {
        $npmPath = Get-WinDependBashCommand -Name 'npm'
    }

    return $npmPath
}

function Initialize-WinDependBashNpm {
    [CmdletBinding()]
    param()

    $npmPath = Get-WinDependBashNpm

    # Install Node.js LTS only when npm is unavailable.
    if ([string]::IsNullOrWhiteSpace($npmPath)) {
        Write-WinDependBashStatus `
            -Level WARN `
            -Message 'npm was not found. Installing Node.js LTS...'

        Install-WinDependBashPackage `
            -Name 'Node.js LTS' `
            -PackageId 'OpenJS.NodeJS.LTS'

        $npmPath = Get-WinDependBashNpm
    }

    if ([string]::IsNullOrWhiteSpace($npmPath)) {
        throw 'npm was not found after installing Node.js LTS.'
    }

    $nodePath = Get-WinDependBashCommand -Name 'node.exe'

    if ([string]::IsNullOrWhiteSpace($nodePath)) {
        $nodePath = Get-WinDependBashCommand -Name 'node'
    }

    if ([string]::IsNullOrWhiteSpace($nodePath)) {
        throw 'Node.js was not found, although npm is available.'
    }

    # Verify Node.js.
    $nodeVersion = Get-WinDependBashCommandVersion `
        -Path $nodePath `
        -ArgumentList @('--version')

    if ($nodeVersion -notmatch '^v\d+\.\d+\.\d+') {
        throw "Node.js returned an invalid version string: $nodeVersion"
    }

    # Verify npm.
    $npmVersion = Get-WinDependBashCommandVersion `
        -Path $npmPath `
        -ArgumentList @('--version')

    if ($npmVersion -notmatch '^\d+\.\d+\.\d+') {
        throw "npm returned an invalid version string: $npmVersion"
    }

    Set-WinDependBashStateProperty `
        -Name 'NpmPath' `
        -Value $npmPath

    Set-WinDependBashStateProperty `
        -Name 'BashNodePath' `
        -Value $nodePath

    Write-WinDependBashStatus `
        -Level OK `
        -Message "Node.js verified: $nodeVersion"

    Write-WinDependBashStatus `
        -Level OK `
        -Message "npm verified: $npmVersion"

    return $npmPath
}

# ---------------------------------------------------------------------------
# Bash Language Server
# ---------------------------------------------------------------------------

function Initialize-WinDependBashLanguageServer {
    [CmdletBinding()]
    param()

    Write-WinDependBashStatus `
        -Level INFO `
        -Message 'Checking Bash Language Server...'

    # Always verify Node.js and npm and record their paths.
    $npmPath = Initialize-WinDependBashNpm

    $serverPath = Get-WinDependBashCommand `
        -Name 'bash-language-server'

    if ([string]::IsNullOrWhiteSpace($serverPath)) {
        Write-WinDependBashStatus `
            -Level INFO `
            -Message 'Installing Bash Language Server through npm...'

        $installOutput = @(
            & $npmPath install --global 'bash-language-server' 2>&1
        )

        $installExitCode = $LASTEXITCODE

        if ($installExitCode -ne 0) {
            $installText = ($installOutput | ForEach-Object {
                [string]$_
            }) -join "`n"

            throw "Bash Language Server installation failed with exit code ${installExitCode}. Output: $installText"
        }

        Update-ProcessPath

        $serverPath = Get-WinDependBashCommand `
            -Name 'bash-language-server'
    }

    if ([string]::IsNullOrWhiteSpace($serverPath)) {
        throw 'Bash Language Server is not available on PATH after installation.'
    }

    # Verify the language server executable.
    $serverVersion = Get-WinDependBashCommandVersion `
        -Path $serverPath `
        -ArgumentList @('--version')

    Set-WinDependBashStateProperty `
        -Name 'BashLanguageServerPath' `
        -Value $serverPath

    Write-WinDependBashStatus `
        -Level OK `
        -Message "Bash Language Server verified: $serverVersion"

    Write-WinDependBashStatus `
        -Level OK `
        -Message "Executable: $serverPath"
}

# ---------------------------------------------------------------------------
# ShellCheck and shfmt
# ---------------------------------------------------------------------------

function Initialize-WinDependBashShellTools {
    [CmdletBinding()]
    param()

    $tools = @(
        @{
            Name = 'ShellCheck'
            PackageId = 'koalaman.shellcheck'
            Executable = 'shellcheck.exe'
            StateProperty = 'ShellCheckPath'
            Arguments = @('--version')
        },
        @{
            Name = 'shfmt'
            PackageId = 'mvdan.shfmt'
            Executable = 'shfmt.exe'
            StateProperty = 'ShfmtPath'
            Arguments = @('--version')
        }
    )

    foreach ($tool in $tools) {
        Write-WinDependBashStatus `
            -Level INFO `
            -Message "Checking $($tool.Name)..."

        $toolPath = Get-WinDependBashCommand -Name $tool.Executable

        if ([string]::IsNullOrWhiteSpace($toolPath)) {
            Install-WinDependBashPackage `
                -Name $tool.Name `
                -PackageId $tool.PackageId

            $toolPath = Get-WinDependBashCommand -Name $tool.Executable
        }

        if ([string]::IsNullOrWhiteSpace($toolPath)) {
            throw "$($tool.Name) was not found on PATH after installation."
        }

        # Verify the executable and its version.
        $toolVersion = Get-WinDependBashCommandVersion `
            -Path $toolPath `
            -ArgumentList $tool.Arguments

        Set-WinDependBashStateProperty `
            -Name $tool.StateProperty `
            -Value $toolPath

        Write-WinDependBashStatus `
            -Level OK `
            -Message "$($tool.Name) verified: $toolVersion"

        Write-WinDependBashStatus `
            -Level OK `
            -Message "Executable: $toolPath"
    }
}

# ---------------------------------------------------------------------------
# Final verification
# ---------------------------------------------------------------------------

function Test-WinDependBashDependencies {
    [CmdletBinding()]
    param()

    Write-WinDependBashStatus `
        -Level INFO `
        -Message 'Verifying Shell dependencies...'

    $state = Get-WinDependState

    $checks = @(
        @{
            Name = 'Git Bash'
            Path = $state.BashPath
        },
        @{
            Name = 'Node.js'
            Path = $state.BashNodePath
        },
        @{
            Name = 'npm'
            Path = $state.NpmPath
        },
        @{
            Name = 'Bash Language Server'
            Path = $state.BashLanguageServerPath
        },
        @{
            Name = 'ShellCheck'
            Path = $state.ShellCheckPath
        },
        @{
            Name = 'shfmt'
            Path = $state.ShfmtPath
        }
    )

    $failed = [System.Collections.Generic.List[string]]::new()

    foreach ($check in $checks) {
        $commandPath = $check.Path

        if ([string]::IsNullOrWhiteSpace($commandPath) -or
            -not (Test-Path -LiteralPath $commandPath -PathType Leaf)) {

            Write-WinDependBashStatus `
                -Level ERROR `
                -Message "$($check.Name) is unavailable."

            $failed.Add($check.Name)
            continue
        }

        Write-WinDependBashStatus `
            -Level OK `
            -Message "$($check.Name): $commandPath"
    }

    if ($failed.Count -gt 0) {
        throw "Shell dependency verification failed: $($failed -join ', ')"
    }

    Write-WinDependBashStatus `
        -Level OK `
        -Message 'All Shell dependencies are available.'
}

# ---------------------------------------------------------------------------
# Public entry point
# ---------------------------------------------------------------------------

function Initialize-WinDependBash {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if ($null -eq $state -or -not $state.Initialized) {
        throw 'WinDepend core is not initialized. Run Initialize-WinDependCore first.'
    }

    if (-not $IsWindows) {
        throw 'Bash language support provisioning is supported on Windows only.'
    }

    if ($null -eq $state.Failures) {
        throw 'WinDepend failure collection is unavailable.'
    }

    # Clear stale Bash failures from earlier runs.
    # Failures belonging to other modules are preserved.
    Clear-WinDependBashFailures

    Write-Host ''
    Write-Host 'Shell language support - Windows dependencies' -ForegroundColor White
    Write-Host ''

    $steps = @(
        @{
            Name = 'Git for Windows Bash'
            Action = { Initialize-WinDependBashRuntime }
        },
        @{
            Name = 'Bash Language Server'
            Action = { Initialize-WinDependBashLanguageServer }
        },
        @{
            Name = 'ShellCheck and shfmt'
            Action = { Initialize-WinDependBashShellTools }
        },
        @{
            Name = 'Shell dependency verification'
            Action = { Test-WinDependBashDependencies }
        }
    )

    foreach ($step in $steps) {
        Invoke-Step -Name $step.Name -Action $step.Action | Out-Null
    }

    # Recalculate failure status from the complete shared failure collection.
    Update-WinDependBashFailureState

    return Get-WinDependState
}

