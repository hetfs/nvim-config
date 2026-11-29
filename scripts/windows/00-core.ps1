# Shared infrastructure and core Windows dependencies.
#
# This file is intended to be dot-sourced by bootstrap.ps1.
# Dot-sourcing defines functions only. It does not install or verify anything.
#
# Runtime:
#   - PowerShell 7+
#
# Explicit entry point:
#   Initialize-WinDependCore
#
# Shared state:
#   Get-WinDependState
#
# Core dependencies:
#   - Windows
#   - WinGet
#   - Python 3.14+
#   - Git for Windows
#   - Lazygit
#   - ShellCheck
#   - WinGet-managed cURL
#   - Git for Windows GNU tar

if ($PSVersionTable.PSVersion.Major -lt 7) {
    throw "PowerShell 7 or later is required. Current version: $($PSVersionTable.PSVersion)"
}

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------------------
# Package identifiers
# ---------------------------------------------------------------------------

$script:WinDependPackages = @{
    Git        = "Git.Git"
    LazyGit    = "JesseDuffield.lazygit"
    Curl       = "cURL.cURL"
    Python     = "Python.Python.3.14"
    ShellCheck = "koalaman.shellcheck"
    Neovim     = "Neovim.Neovim"
    Node       = "OpenJS.NodeJS"
    Ripgrep    = "BurntSushi.ripgrep.MSVC"
    Fd         = "sharkdp.fd"
    Fzf        = "junegunn.fzf"
    WinLibs    = "BrechtSanders.WinLibs.POSIX.UCRT"
    TreeSitter = "tree-sitter.tree-sitter-cli"
}

$script:WinDependPythonMinimumVersion = [version]"3.14.0"

# Shared state is initialized by Initialize-WinDependCore.
$script:WinDependState = $null

# ---------------------------------------------------------------------------
# Status reporting
# ---------------------------------------------------------------------------

function Write-Status {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateSet("INFO", "OK", "WARN", "ERROR")]
        [string] $Level,

        [Parameter(Mandatory)]
        [string] $Message
    )

    $color = switch ($Level) {
        "INFO"  { "Cyan" }
        "OK"    { "Green" }
        "WARN"  { "Yellow" }
        "ERROR" { "Red" }
    }

    Write-Host "[$Level] $Message" -ForegroundColor $color
}

# ---------------------------------------------------------------------------
# Shared state
# ---------------------------------------------------------------------------

function Initialize-WinDependState {
    [CmdletBinding()]
    param()

    $script:WinDependState = [PSCustomObject]@{
        Initialized         = $false
        Failed              = $false
        InstalledAnyPackage = $false
        Failures            = [System.Collections.Generic.List[string]]::new()

        # Python interpreter information is available to every module.
        PythonPath          = $null
        PythonPrefixArgs    = @()
        PythonVersion       = $null
    }

    return $script:WinDependState
}

function Get-WinDependState {
    [CmdletBinding()]
    param()

    if ($null -eq $script:WinDependState) {
        throw "Shared dependency state has not been initialized. Run Initialize-WinDependCore first."
    }

    return $script:WinDependState
}

# ---------------------------------------------------------------------------
# Independent step execution
# ---------------------------------------------------------------------------

function Invoke-Step {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [scriptblock] $Action
    )

    Write-Status -Level INFO -Message $Name

    try {
        & $Action

        Write-Status -Level OK -Message "$Name completed."

        return $true
    }
    catch {
        $message = "${Name}: $($_.Exception.Message)"

        Write-Status -Level ERROR -Message $message

        if ($null -ne $script:WinDependState) {
            $script:WinDependState.Failed = $true
            $script:WinDependState.Failures.Add($message)
        }

        return $false
    }
}

# ---------------------------------------------------------------------------
# Application discovery
# ---------------------------------------------------------------------------

function Get-Application {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string] $Name
    )

    $application = Get-Command `
        -Name $Name `
        -CommandType Application `
        -ErrorAction SilentlyContinue |
        Select-Object -First 1

    if ($null -eq $application) {
        return $null
    }

    return $application.Source
}

# ---------------------------------------------------------------------------
# Windows PATH
# ---------------------------------------------------------------------------

function Add-System32ToPath {
    [CmdletBinding()]
    param()

    if ([string]::IsNullOrWhiteSpace($env:SystemRoot)) {
        throw "The Windows SystemRoot environment variable is unavailable."
    }

    $system32 = Join-Path $env:SystemRoot "System32"

    if (-not (Test-Path -LiteralPath $system32 -PathType Container)) {
        throw "Windows System32 directory was not found: $system32"
    }

    $pathEntries = @(
        $env:Path -split [IO.Path]::PathSeparator |
            Where-Object {
                -not [string]::IsNullOrWhiteSpace($_)
            }
    )

    $exists = $false

    foreach ($entry in $pathEntries) {
        if ([string]::Equals(
                $entry.Trim().Trim('"').TrimEnd("\"),
                $system32.TrimEnd("\"),
                [StringComparison]::OrdinalIgnoreCase
            )) {
            $exists = $true
            break
        }
    }

    if (-not $exists) {
        if ([string]::IsNullOrWhiteSpace($env:Path)) {
            $env:Path = $system32
        }
        else {
            $env:Path = "$system32$([IO.Path]::PathSeparator)$env:Path"
        }
    }
}

function Update-ProcessPath {
    [CmdletBinding()]
    param()

    # Preserve process-scoped PATH changes first.
    # Then merge machine and user PATH entries without duplicates.

    $pathEntries = [System.Collections.Generic.List[string]]::new()

    $seenEntries = [System.Collections.Generic.HashSet[string]]::new(
        [System.StringComparer]::OrdinalIgnoreCase
    )

    $pathSources = @(
        $env:Path
        [Environment]::GetEnvironmentVariable("Path", "Machine")
        [Environment]::GetEnvironmentVariable("Path", "User")
    )

    foreach ($pathSource in $pathSources) {
        if ([string]::IsNullOrWhiteSpace($pathSource)) {
            continue
        }

        foreach ($entry in ($pathSource -split [IO.Path]::PathSeparator)) {
            $normalizedEntry = $entry.Trim().Trim('"').TrimEnd("\")

            if ([string]::IsNullOrWhiteSpace($normalizedEntry)) {
                continue
            }

            if ($seenEntries.Add($normalizedEntry)) {
                $pathEntries.Add($normalizedEntry)
            }
        }
    }

    $env:Path = $pathEntries -join [IO.Path]::PathSeparator

    Add-System32ToPath
}

# ---------------------------------------------------------------------------
# WinGet
# ---------------------------------------------------------------------------

function Get-Winget {
    [CmdletBinding()]
    param()

    $wingetPath = Get-Application -Name "winget.exe"

    if ([string]::IsNullOrWhiteSpace($wingetPath)) {
        throw "WinGet was not found. Install or repair the App Installer package."
    }

    return $wingetPath
}

function Invoke-WingetInstall {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string] $PackageId
    )

    $winget = Get-Winget

    Write-Status -Level INFO -Message "Installing WinGet package: $PackageId"

    & $winget install `
        --id $PackageId `
        --exact `
        --accept-source-agreements `
        --accept-package-agreements `
        --silent

    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0) {
        throw "WinGet installation failed for '$PackageId' with exit code $exitCode."
    }

    $state = Get-WinDependState
    $state.InstalledAnyPackage = $true

    Update-ProcessPath
}

function Get-OrInstallCommand {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [string] $PackageId
    )

    $application = Get-Application -Name $Name

    if ($null -eq $application) {
        Invoke-WingetInstall -PackageId $PackageId

        Update-ProcessPath

        $application = Get-Application -Name $Name
    }

    if ($null -eq $application) {
        throw "Required command '$Name' is still unavailable after installing '$PackageId'."
    }

    return $application
}

# ---------------------------------------------------------------------------
# Python
# ---------------------------------------------------------------------------

function Get-CorePythonCommand {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string[]] $Names
    )

    foreach ($name in $Names) {
        $command = Get-Command `
            -Name $name `
            -CommandType Application `
            -ErrorAction SilentlyContinue |
            Select-Object -First 1

        if ($null -ne $command) {
            return $command.Source
        }
    }

    return $null
}

function Get-CorePythonInterpreter {
    [CmdletBinding()]
    param()

    $candidates = [System.Collections.Generic.List[object]]::new()

    # Prefer the Python 3.14 launcher.
    $launcher = Get-CorePythonCommand -Names @(
        "py.exe",
        "py"
    )

    if ($launcher) {
        $candidates.Add(@{
            Executable = $launcher
            PrefixArgs = @("-3.14")
            Source     = "Python launcher -3.14"
        })
    }

    # Check a directly discoverable Python executable.
    $python = Get-CorePythonCommand -Names @(
        "python.exe",
        "python"
    )

    if ($python) {
        $candidates.Add(@{
            Executable = $python
            PrefixArgs = @()
            Source     = "Python executable"
        })
    }

    # Last fallback: the launcher's default Python 3 installation.
    # The minimum version check still applies.
    if ($launcher) {
        $candidates.Add(@{
            Executable = $launcher
            PrefixArgs = @("-3")
            Source     = "Python launcher -3"
        })
    }

    foreach ($candidate in $candidates) {
        try {
            if (-not (Test-Path -LiteralPath $candidate.Executable -PathType Leaf)) {
                continue
            }

            $arguments = @($candidate.PrefixArgs) + @(
                "-c",
                "import sys; print('.'.join(map(str, sys.version_info[:3])))"
            )

            $output = @(
                & $candidate.Executable @arguments 2>&1
            )

            $exitCode = $LASTEXITCODE

            if ($exitCode -ne 0) {
                continue
            }

            $versionText = ($output | Out-String).Trim()

            if ($versionText -notmatch '^\d+\.\d+\.\d+$') {
                continue
            }

            $version = [version]$versionText

            if ($version -lt $script:WinDependPythonMinimumVersion) {
                continue
            }

            return [PSCustomObject]@{
                Executable = $candidate.Executable
                PrefixArgs = $candidate.PrefixArgs
                Version    = $version
                Source     = $candidate.Source
            }
        }
        catch {
            continue
        }
    }

    return $null
}

function Get-OrInstallPython {
    [CmdletBinding()]
    param()

    Write-Status -Level INFO -Message "Checking Python 3.14 or newer..."

    $interpreter = Get-CorePythonInterpreter

    if ($null -eq $interpreter) {
        Write-Status -Level INFO -Message "Installing Python 3.14 through WinGet..."

        Invoke-WingetInstall -PackageId $script:WinDependPackages.Python

        Update-ProcessPath

        $interpreter = Get-CorePythonInterpreter
    }

    if ($null -eq $interpreter) {
        throw "Python 3.14 or newer was not found after installation."
    }

    $state = Get-WinDependState

    $state.PythonPath = $interpreter.Executable
    $state.PythonPrefixArgs = @($interpreter.PrefixArgs)
    $state.PythonVersion = $interpreter.Version.ToString()

    Write-Status -Level OK -Message (
        "Python $($interpreter.Version) verified: $($interpreter.Executable)"
    )

    Write-Status -Level INFO -Message (
        "Interpreter selection: $($interpreter.Source)"
    )

    return $interpreter
}

# ---------------------------------------------------------------------------
# Git for Windows
# ---------------------------------------------------------------------------

function Get-OrInstallGit {
    [CmdletBinding()]
    param()

    $gitPath = Get-OrInstallCommand `
        -Name "git.exe" `
        -PackageId $script:WinDependPackages.Git

    $versionOutput = & $gitPath --version 2>&1
    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0 -or "$versionOutput" -notmatch "^git version\s+") {
        throw "Git was found but could not be verified. Executable: $gitPath"
    }

    Write-Status -Level OK -Message "Git verified: $versionOutput"

    return $gitPath
}

# ---------------------------------------------------------------------------
# Lazygit
# ---------------------------------------------------------------------------

function Get-OrInstallLazyGit {
    [CmdletBinding()]
    param()

    $lazyGitPath = Get-OrInstallCommand `
        -Name "lazygit.exe" `
        -PackageId $script:WinDependPackages.LazyGit

    $versionOutput = @(& $lazyGitPath --version 2>&1)
    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0) {
        throw "Lazygit version check failed with exit code $exitCode."
    }

    if ($versionOutput.Count -eq 0) {
        throw "Lazygit returned no version information."
    }

    $versionText = ($versionOutput | ForEach-Object {
        [string]$_
    }) -join " "

    if ([string]::IsNullOrWhiteSpace($versionText)) {
        throw "Lazygit returned empty version information."
    }

    Write-Status -Level OK -Message "Lazygit verified: $versionText"

    return $lazyGitPath
}

# ---------------------------------------------------------------------------
# ShellCheck
# ---------------------------------------------------------------------------

function Get-OrInstallShellCheck {
    [CmdletBinding()]
    param()

    $shellCheckPath = Get-OrInstallCommand `
        -Name "shellcheck.exe" `
        -PackageId $script:WinDependPackages.ShellCheck

    $versionOutput = @(& $shellCheckPath --version 2>&1)
    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0) {
        throw "ShellCheck version check failed with exit code $exitCode."
    }

    $versionText = ($versionOutput | Out-String).Trim()

    if ($versionText -notmatch '(?m)^version:\s*(?<Version>\d+\.\d+\.\d+)\s*$') {
        throw "Unable to determine ShellCheck version. Output: $versionText"
    }

    $version = $Matches.Version

    Write-Status -Level OK -Message "ShellCheck verified: $version"

    return $shellCheckPath
}

# ---------------------------------------------------------------------------
# WinGet-managed cURL
# ---------------------------------------------------------------------------

function Get-OrInstallCurl {
    [CmdletBinding()]
    param()

    if ([string]::IsNullOrWhiteSpace($env:LOCALAPPDATA)) {
        throw "The LOCALAPPDATA environment variable is unavailable."
    }

    $curlPath = Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Links\curl.exe"

    if (-not (Test-Path -LiteralPath $curlPath -PathType Leaf)) {
        Invoke-WingetInstall -PackageId $script:WinDependPackages.Curl

        Update-ProcessPath
    }

    if (-not (Test-Path -LiteralPath $curlPath -PathType Leaf)) {
        throw "WinGet-managed cURL was not found at the expected path: $curlPath"
    }

    $versionOutput = & $curlPath --version 2>&1
    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0 -or "$versionOutput" -notmatch "^curl\s+") {
        throw "The cURL executable could not be verified: $curlPath"
    }

    Write-Status -Level OK -Message "WinGet-managed cURL verified: $curlPath"

    return $curlPath
}

# ---------------------------------------------------------------------------
# Git for Windows GNU tar
# ---------------------------------------------------------------------------

function Get-GitTar {
    [CmdletBinding()]
    param()

    $gitPath = Get-Application -Name "git.exe"

    if ([string]::IsNullOrWhiteSpace($gitPath)) {
        throw "Git must be available before Git for Windows GNU tar can be verified."
    }

    $gitDirectory = Split-Path -Parent $gitPath
    $gitDirectoryName = Split-Path -Leaf $gitDirectory

    # Git for Windows may resolve git.exe from either:
    #   <GitRoot>\bin\git.exe
    #   <GitRoot>\cmd\git.exe

    if ($gitDirectoryName -notin @("bin", "cmd")) {
        throw "Cannot determine the Git for Windows installation root from: $gitPath"
    }

    $gitRoot = Split-Path -Parent $gitDirectory

    if (-not (Test-Path -LiteralPath $gitRoot -PathType Container)) {
        throw "Git for Windows installation directory was not found: $gitRoot"
    }

    $gitUsrBin = Join-Path $gitRoot "usr\bin"
    $tarPath = Join-Path $gitUsrBin "tar.exe"

    if (-not (Test-Path -LiteralPath $tarPath -PathType Leaf)) {
        throw "Git for Windows GNU tar was not found: $tarPath"
    }

    # Prioritize Git for Windows GNU utilities in the current process.
    # Remove duplicate entries before adding the preferred directory.

    $remainingEntries = @(
        $env:Path -split [IO.Path]::PathSeparator |
            Where-Object {
                -not [string]::IsNullOrWhiteSpace($_) -and
                -not [string]::Equals(
                    $_.Trim().Trim('"').TrimEnd("\"),
                    $gitUsrBin.TrimEnd("\"),
                    [StringComparison]::OrdinalIgnoreCase
                )
            }
    )

    $env:Path = (@($gitUsrBin) + $remainingEntries) -join [IO.Path]::PathSeparator

    # Verify GNU tar directly.

    $versionOutput = & $tarPath --version 2>&1
    $exitCode = $LASTEXITCODE
    $versionText = ($versionOutput | Out-String).Trim()

    if ($exitCode -ne 0 -or $versionText -notmatch "^tar \(GNU tar\)") {
        throw "Git for Windows GNU tar verification failed. Output: $versionText"
    }

    # Verify PATH resolves to the expected executable.

    $resolvedTar = Get-Application -Name "tar.exe"

    if (-not [string]::Equals(
            $resolvedTar,
            $tarPath,
            [StringComparison]::OrdinalIgnoreCase
        )) {
        throw "PATH does not resolve to Git for Windows GNU tar. Expected: $tarPath. Resolved: $resolvedTar"
    }

    Write-Status -Level OK -Message "Git for Windows GNU tar verified: $tarPath"

    return $tarPath
}

# ---------------------------------------------------------------------------
# Core initialization
# ---------------------------------------------------------------------------

function Initialize-WinDependCore {
    [CmdletBinding()]
    param()

    Initialize-WinDependState | Out-Null

    Write-Status -Level INFO -Message "Initializing shared Windows dependency infrastructure."

    if ($env:OS -ne "Windows_NT") {
        throw "This dependency provisioner supports Windows only."
    }

    Add-System32ToPath

    # WinGet is required by the installation helpers.
    # Fail initialization immediately if it is unavailable.

    $wingetPath = Get-Winget

    Write-Status -Level OK -Message "WinGet verified: $wingetPath"

    # Each core dependency is checked independently.
    # A failure in one dependency does not prevent remaining checks.

    Invoke-Step -Name "Install and verify Python" -Action {
        Get-OrInstallPython | Out-Null
    } | Out-Null

    Invoke-Step -Name "Verify Git for Windows" -Action {
        Get-OrInstallGit | Out-Null
    } | Out-Null

    Invoke-Step -Name "Verify Lazygit" -Action {
        Get-OrInstallLazyGit | Out-Null
    } | Out-Null

    Invoke-Step -Name "Install and verify ShellCheck" -Action {
        Get-OrInstallShellCheck | Out-Null
    } | Out-Null

    Invoke-Step -Name "Verify WinGet-managed cURL" -Action {
        Get-OrInstallCurl | Out-Null
    } | Out-Null

    Invoke-Step -Name "Verify Git for Windows GNU tar" -Action {
        Get-GitTar | Out-Null
    } | Out-Null

    $state = Get-WinDependState

    $state.Initialized = $true

    if ($state.Failed) {
        Write-Status -Level WARN -Message "Core initialization completed with one or more failures."
    }
    else {
        Write-Status -Level OK -Message "Core initialization completed successfully."
    }

    return $state
}

