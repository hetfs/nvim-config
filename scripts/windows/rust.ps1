#Requires -Version 7.0

<#
.SYNOPSIS
    Installs and verifies the Rust MSVC development environment for nvim-config.

.DESCRIPTION
    Installs or verifies:
      - Rustup
      - Stable Rust toolchain
      - x86_64-pc-windows-msvc target
      - rustfmt
      - clippy
      - rust-src
      - rust-analyzer
      - Visual Studio C++ Build Tools workload
      - MSVC x64 compiler and linker
      - Windows SDK

    The script does not persistently modify the system PATH.

.PARAMETER Check
    Performs verification only. Does not install or modify software.

.PARAMETER Update
    Updates the stable Rust toolchain and provisions missing dependencies.

.EXAMPLE
    .\rust.ps1

.EXAMPLE
    .\rust.ps1 -Check

.EXAMPLE
    .\rust.ps1 -Update
#>

[CmdletBinding()]
param(
    [switch]$Check,
    [switch]$Update
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

$script:RustToolchain = 'stable'
$script:RustTarget = 'x86_64-pc-windows-msvc'

$script:RustComponents = @(
    'rustfmt'
    'clippy'
    'rust-src'
    'rust-analyzer'
)

$script:VisualStudioWorkload = 'Microsoft.VisualStudio.Workload.VCTools'
$script:VisualStudioBuildToolsId = 'Microsoft.VisualStudio.2022.BuildTools'

$script:VisualStudioInstallerUrl =
    'https://visualstudio.microsoft.com/visual-cpp-build-tools/'

$script:Rustup = $null
$script:VsWhere = $null
$script:VsDevCmd = $null
$script:VisualStudioPath = $null
$script:WindowsSdkPath = $null

# ---------------------------------------------------------------------------
# Logging
# ---------------------------------------------------------------------------

function Write-Info {
    param([Parameter(Mandatory)][string]$Message)

    Write-Host "[INFO] $Message" -ForegroundColor Cyan
}

function Write-Pass {
    param([Parameter(Mandatory)][string]$Message)

    Write-Host "[PASS] $Message" -ForegroundColor Green
}

function Write-Warn {
    param([Parameter(Mandatory)][string]$Message)

    Write-Host "[WARN] $Message" -ForegroundColor Yellow
}

function Write-Fail {
    param([Parameter(Mandatory)][string]$Message)

    Write-Host "[FAIL] $Message" -ForegroundColor Red
}

function Write-Section {
    param([Parameter(Mandatory)][string]$Message)

    Write-Host ''
    Write-Info $Message
}

# ---------------------------------------------------------------------------
# Native command helpers
# ---------------------------------------------------------------------------

function Invoke-NativeCommand {
    param(
        [Parameter(Mandatory)]
        [string]$FilePath,

        [string[]]$ArgumentList = @(),

        [Parameter(Mandatory)]
        [string]$FailureMessage
    )

    if (-not (Test-Path -LiteralPath $FilePath -PathType Leaf)) {
        throw "Executable not found: $FilePath"
    }

    & $FilePath @ArgumentList

    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0) {
        throw "$FailureMessage Exit code: $exitCode"
    }
}

function Get-NativeOutput {
    param(
        [Parameter(Mandatory)]
        [string]$FilePath,

        [string[]]$ArgumentList = @(),

        [Parameter(Mandatory)]
        [string]$FailureMessage
    )

    if (-not (Test-Path -LiteralPath $FilePath -PathType Leaf)) {
        throw "Executable not found: $FilePath"
    }

    $output = @(& $FilePath @ArgumentList 2>&1)
    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0) {
        $details = ($output | ForEach-Object { "$_" }) -join [Environment]::NewLine
        throw "$FailureMessage Exit code: $exitCode. $details"
    }

    return $output
}

function Find-Executable {
    param(
        [Parameter(Mandatory)]
        [string]$Name
    )

    $command = Get-Command $Name -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1

    if ($command) {
        return $command.Source
    }

    return $null
}

# ---------------------------------------------------------------------------
# Environment and platform
# ---------------------------------------------------------------------------

function Test-Platform {
    Write-Section 'Checking the execution environment...'

    if ($PSVersionTable.PSVersion.Major -lt 7) {
        throw 'PowerShell 7 or later is required.'
    }

    Write-Pass "PowerShell $($PSVersionTable.PSVersion) detected."

    if (-not [OperatingSystem]::IsWindows()) {
        throw 'This script supports Windows only.'
    }

    if (-not [Environment]::Is64BitOperatingSystem) {
        throw 'A 64-bit Windows installation is required.'
    }

    if ($env:PROCESSOR_ARCHITECTURE -ne 'AMD64') {
        throw 'Run this script from a native x64 PowerShell process.'
    }

    Write-Pass 'Windows x64 platform detected.'
}

function Update-ProcessPath {
    Write-Info 'Refreshing the process PATH...'

    $paths = [System.Collections.Generic.List[string]]::new()

    $sources = @(
        $env:Path
        [Environment]::GetEnvironmentVariable('Path', 'User')
        [Environment]::GetEnvironmentVariable('Path', 'Machine')
        (Join-Path $HOME '.cargo\bin')
    )

    $seen = [System.Collections.Generic.HashSet[string]]::new(
        [StringComparer]::OrdinalIgnoreCase
    )

    foreach ($source in $sources) {
        if ([string]::IsNullOrWhiteSpace($source)) {
            continue
        }

        foreach ($entry in ($source -split ';')) {
            $candidate = $entry.Trim().Trim('"')

            if ([string]::IsNullOrWhiteSpace($candidate)) {
                continue
            }

            if ($seen.Add($candidate)) {
                $paths.Add($candidate)
            }
        }
    }

    $env:Path = $paths -join ';'

    Write-Pass 'Process PATH refreshed; persistent PATH was not changed.'
}

# ---------------------------------------------------------------------------
# Rustup and Rust toolchain
# ---------------------------------------------------------------------------

function Find-Rustup {
    $candidate = Find-Executable -Name 'rustup.exe'

    if ($candidate) {
        return $candidate
    }

    $candidate = Join-Path $HOME '.cargo\bin\rustup.exe'

    if (Test-Path -LiteralPath $candidate -PathType Leaf) {
        return $candidate
    }

    return $null
}

function Install-Rustup {
    if ($Check) {
        throw 'Rustup is missing. Check mode cannot install software.'
    }

    $winget = Find-Executable -Name 'winget.exe'

    if (-not $winget) {
        throw 'Rustup is missing and WinGet is unavailable. Install WinGet or Rustup manually.'
    }

    Write-Info 'Installing Rustup with WinGet...'

    Invoke-NativeCommand `
        -FilePath $winget `
        -ArgumentList @(
            'install'
            '--id'
            'Rustlang.Rustup'
            '--exact'
            '--source'
            'winget'
            '--accept-package-agreements'
            '--accept-source-agreements'
        ) `
        -FailureMessage 'Rustup installation failed.'

    Update-ProcessPath

    $script:Rustup = Find-Rustup

    if (-not $script:Rustup) {
        throw 'Rustup installation completed, but rustup.exe could not be found.'
    }

    Write-Pass "Rustup installed: $script:Rustup"
}

function Initialize-Rustup {
    Write-Section 'Checking Rustup and the Rust toolchain...'

    $script:Rustup = Find-Rustup

    if (-not $script:Rustup) {
        if ($Check) {
            throw 'Rustup is not installed. Check mode cannot install it.'
        }

        Install-Rustup
    }
    else {
        Write-Pass "Rustup found: $script:Rustup"
    }

    Invoke-NativeCommand `
        -FilePath $script:Rustup `
        -ArgumentList @('--version') `
        -FailureMessage 'Unable to execute Rustup.'

    $toolchains = Get-NativeOutput `
        -FilePath $script:Rustup `
        -ArgumentList @('toolchain', 'list') `
        -FailureMessage 'Unable to list installed Rust toolchains.'

    $stableInstalled = @(
        $toolchains | Where-Object {
            "$_" -match '^stable(?:-| \()'
        }
    ).Count -gt 0

    if (-not $stableInstalled) {
        if ($Check) {
            throw 'The stable Rust toolchain is not installed.'
        }

        Write-Info 'Installing the stable Rust toolchain...'

        Invoke-NativeCommand `
            -FilePath $script:Rustup `
            -ArgumentList @(
                'toolchain'
                'install'
                'stable'
                '--profile'
                'minimal'
            ) `
            -FailureMessage 'Stable Rust toolchain installation failed.'
    }

    if ($Update) {
        Write-Info 'Updating the stable Rust toolchain...'

        Invoke-NativeCommand `
            -FilePath $script:Rustup `
            -ArgumentList @('update', 'stable') `
            -FailureMessage 'Stable Rust toolchain update failed.'
    }

    if (-not $Check) {
        Write-Info 'Setting the stable Rust toolchain as the default...'

        Invoke-NativeCommand `
            -FilePath $script:Rustup `
            -ArgumentList @('default', 'stable') `
            -FailureMessage 'Unable to set the stable Rust toolchain as default.'

        Write-Info "Installing the $script:RustTarget Rust target..."

        Invoke-NativeCommand `
            -FilePath $script:Rustup `
            -ArgumentList @(
                'target'
                'add'
                $script:RustTarget
                '--toolchain'
                'stable'
            ) `
            -FailureMessage 'Rust target installation failed.'

        Write-Info 'Installing Rust development components...'

        $componentArguments = @(
            'component'
            'add'
            '--toolchain'
            'stable'
        ) + @($script:RustComponents)

        Invoke-NativeCommand `
            -FilePath $script:Rustup `
            -ArgumentList $componentArguments `
            -FailureMessage 'Rust component installation failed.'
    }

    Test-RustInstallation
}

function Test-RustInstallation {
    Write-Info 'Verifying installed Rust components...'

    $components = Get-NativeOutput `
        -FilePath $script:Rustup `
        -ArgumentList @(
            'component'
            'list'
            '--toolchain'
            'stable'
        ) `
        -FailureMessage 'Unable to list Rust components.'

    $missingComponents = [System.Collections.Generic.List[string]]::new()

    foreach ($component in $script:RustComponents) {
        $pattern = '^{0}(?:-| )' -f [regex]::Escape($component)

        $installed = @(
            $components | Where-Object {
                "$_" -match $pattern -and "$_" -match '\(installed\)'
            }
        ).Count -gt 0

        if ($installed) {
            Write-Pass "Rust component available: $component"
        }
        else {
            $missingComponents.Add($component)
            Write-Warn "Rust component missing: $component"
        }
    }

    if ($missingComponents.Count -gt 0) {
        throw "Missing Rust components: $($missingComponents -join ', ')."
    }

    Write-Info "Verifying the $script:RustTarget target..."

    $targets = Get-NativeOutput `
        -FilePath $script:Rustup `
        -ArgumentList @(
            'target'
            'list'
            '--toolchain'
            'stable'
            '--installed'
        ) `
        -FailureMessage 'Unable to list installed Rust targets.'

    if (@($targets | Where-Object {
        "$_".Trim() -eq $script:RustTarget
    }).Count -eq 0) {
        throw "Rust target is missing: $script:RustTarget"
    }

    Write-Pass "Rust target available: $script:RustTarget"

    $cargoBin = Split-Path $script:Rustup -Parent

    Invoke-NativeCommand `
        -FilePath (Join-Path $cargoBin 'rustc.exe') `
        -ArgumentList @('--version') `
        -FailureMessage 'Rust compiler verification failed.'

    Invoke-NativeCommand `
        -FilePath (Join-Path $cargoBin 'cargo.exe') `
        -ArgumentList @('--version') `
        -FailureMessage 'Cargo verification failed.'

    Write-Pass 'Rust toolchain, target, and required components are available.'
}

# ---------------------------------------------------------------------------
# Visual Studio discovery
# ---------------------------------------------------------------------------

function Find-VsWhere {
    $candidates = @(
        (Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe')
        (Join-Path $env:ProgramFiles 'Microsoft Visual Studio\Installer\vswhere.exe')
    )

    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate -PathType Leaf) {
            return $candidate
        }
    }

    return (Find-Executable -Name 'vswhere.exe')
}

function Get-VisualStudioInstallations {
    Write-Info 'Searching for existing Visual Studio installations...'

    $installations = [System.Collections.Generic.List[string]]::new()

    $script:VsWhere = Find-VsWhere

    if ($script:VsWhere) {
        Write-Pass "vswhere found: $script:VsWhere"

        $results = @(
            & $script:VsWhere -all -products '*' -property installationPath 2>$null
        )

        $exitCode = $LASTEXITCODE

        if ($exitCode -eq 0) {
            foreach ($result in $results) {
                $path = "$result".Trim()

                if (
                    $path -and
                    (Test-Path -LiteralPath $path -PathType Container) -and
                    -not $installations.Contains($path)
                ) {
                    $installations.Add($path)
                }
            }
        }
    }

    # Filesystem fallback for installations not returned by vswhere.
    $visualStudioRoot = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio'

    if (Test-Path -LiteralPath $visualStudioRoot -PathType Container) {
        foreach ($year in Get-ChildItem -LiteralPath $visualStudioRoot -Directory -ErrorAction SilentlyContinue) {
            foreach ($edition in Get-ChildItem -LiteralPath $year.FullName -Directory -ErrorAction SilentlyContinue) {
                if (
                    (Test-Path (Join-Path $edition.FullName 'Common7\Tools\VsDevCmd.bat')) -and
                    -not $installations.Contains($edition.FullName)
                ) {
                    $installations.Add($edition.FullName)
                }
            }
        }
    }

    Write-Info "Found $($installations.Count) Visual Studio installation(s)."

    return @($installations)
}

function Get-MsvcInstallationDetails {
    param(
        [Parameter(Mandatory)]
        [string]$InstallationPath
    )

    $compilerRoot = Join-Path $InstallationPath 'VC\Tools\MSVC'

    if (-not (Test-Path -LiteralPath $compilerRoot -PathType Container)) {
        return $null
    }

    $versions = Get-ChildItem -LiteralPath $compilerRoot -Directory -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending

    foreach ($version in $versions) {
        $binDirectory = Join-Path $version.FullName 'bin\Hostx64\x64'

        $compiler = Join-Path $binDirectory 'cl.exe'
        $linker = Join-Path $binDirectory 'link.exe'

        $devCmd = Join-Path $InstallationPath 'Common7\Tools\VsDevCmd.bat'

        if (
            (Test-Path -LiteralPath $compiler -PathType Leaf) -and
            (Test-Path -LiteralPath $linker -PathType Leaf) -and
            (Test-Path -LiteralPath $devCmd -PathType Leaf)
        ) {
            return [PSCustomObject]@{
                InstallationPath = $InstallationPath
                Version          = $version.Name
                Compiler         = $compiler
                Linker           = $linker
                VsDevCmd         = $devCmd
            }
        }
    }

    return $null
}

function Find-CompleteMsvcInstallation {
    param(
        [string[]]$Installations
    )

    foreach ($installation in $Installations) {
        Write-Info "Checking Visual Studio installation: $installation"

        $details = Get-MsvcInstallationDetails -InstallationPath $installation

        if ($details) {
            Write-Pass "MSVC x64 toolchain found: $($details.Version)"
            return $details
        }

        Write-Info 'The installation does not contain a complete MSVC x64 toolchain.'
    }

    return $null
}

function Find-VisualStudioInstaller {
    $candidates = @(
        (Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\setup.exe')
        (Join-Path $env:ProgramFiles 'Microsoft Visual Studio\Installer\setup.exe')
    )

    if ($script:VsWhere) {
        $installerDirectory = Split-Path $script:VsWhere -Parent
        $candidates += Join-Path $installerDirectory 'setup.exe'
    }

    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate -PathType Leaf) {
            return $candidate
        }
    }

    return $null
}

# ---------------------------------------------------------------------------
# Visual Studio workload installation
# ---------------------------------------------------------------------------

function Install-MsvcWorkload {
    param(
        [Parameter(Mandatory)]
        [string]$InstallerPath,

        [Parameter(Mandatory)]
        [string]$InstallationPath
    )

    if ($Check) {
        throw 'Check mode cannot modify Visual Studio.'
    }

    if (-not (Test-Path -LiteralPath $InstallerPath -PathType Leaf)) {
        throw "Visual Studio Installer not found: $InstallerPath"
    }

    Write-Info 'Adding the Visual Studio C++ Build Tools workload...'
    Write-Info 'The installer may request administrator approval.'

    # Do not pass --wait to setup.exe modify.
    # PowerShell waits for the installer process instead.
    $arguments = 'modify --installPath "{0}" --add {1} --includeRecommended --passive --norestart' -f `
        $InstallationPath, $script:VisualStudioWorkload

    try {
        $process = Start-Process `
            -FilePath $InstallerPath `
            -ArgumentList $arguments `
            -Verb RunAs `
            -Wait `
            -PassThru `
            -ErrorAction Stop

        if ($process.ExitCode -notin @(0, 3010)) {
            throw "Visual Studio Installer failed with exit code $($process.ExitCode)."
        }

        if ($process.ExitCode -eq 3010) {
            Write-Warn 'Visual Studio reports that a restart is required.'
        }
        else {
            Write-Pass 'Visual Studio Installer completed successfully.'
        }
    }
    catch {
        throw "Visual Studio workload modification failed: $($_.Exception.Message)"
    }
}

function Install-VisualStudioBuildTools {
    if ($Check) {
        throw 'Check mode cannot install Visual Studio Build Tools.'
    }

    $winget = Find-Executable -Name 'winget.exe'

    if (-not $winget) {
        throw 'WinGet is required to install Visual Studio Build Tools automatically.'
    }

    Write-Info 'No Visual Studio installation was found.'
    Write-Info 'Installing Visual Studio Build Tools with the C++ workload...'

    $override = '--wait --quiet --norestart --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended'

    Invoke-NativeCommand `
        -FilePath $winget `
        -ArgumentList @(
            'install'
            '--id'
            $script:VisualStudioBuildToolsId
            '--exact'
            '--source'
            'winget'
            '--accept-package-agreements'
            '--accept-source-agreements'
            '--override'
            $override
        ) `
        -FailureMessage 'Visual Studio Build Tools installation failed.'
}

function Initialize-VisualStudio {
    Write-Section 'Initializing the MSVC x64 developer environment...'

    $installations = @(Get-VisualStudioInstallations)

    $details = Find-CompleteMsvcInstallation -Installations $installations

    if (-not $details) {
        if ($Check) {
            throw 'No complete MSVC x64 toolchain was found. Check mode cannot install it.'
        }

        if ($installations.Count -gt 0) {
            $installer = Find-VisualStudioInstaller

            if (-not $installer) {
                throw 'Existing Visual Studio installations were found, but setup.exe could not be located.'
            }

            foreach ($installation in $installations) {
                Install-MsvcWorkload `
                    -InstallerPath $installer `
                    -InstallationPath $installation

                $details = Get-MsvcInstallationDetails -InstallationPath $installation

                if ($details) {
                    break
                }
            }
        }
        else {
            Install-VisualStudioBuildTools

            $installations = @(Get-VisualStudioInstallations)
            $details = Find-CompleteMsvcInstallation -Installations $installations
        }
    }

    if (-not $details) {
        throw @'
Visual Studio installations were found, but no complete MSVC x64 toolchain
was detected after the installation operation.

Open Visual Studio Installer, select the Build Tools installation, choose
Modify, and install the Desktop development with C++ workload.
'@
    }

    $script:VisualStudioPath = $details.InstallationPath
    $script:VsDevCmd = $details.VsDevCmd

    Write-Pass "Visual Studio installation: $script:VisualStudioPath"
    Write-Pass "MSVC toolchain version: $($details.Version)"

    Import-MsvcEnvironment -VsDevCmd $script:VsDevCmd

    Test-MsvcExecutables
    Find-WindowsSdk
    Set-RustBuildEnvironment
    Test-MsvcBuild
}

# ---------------------------------------------------------------------------
# MSVC developer environment
# ---------------------------------------------------------------------------

function Import-MsvcEnvironment {
    param(
        [Parameter(Mandatory)]
        [string]$VsDevCmd
    )

    Write-Info 'Loading the Visual Studio x64 developer environment...'

    if (-not (Test-Path -LiteralPath $VsDevCmd -PathType Leaf)) {
        throw "VsDevCmd.bat not found: $VsDevCmd"
    }

    $temporaryDirectory = Join-Path ([IO.Path]::GetTempPath()) (
        'nvim-rust-msvc-' + [guid]::NewGuid().ToString('N')
    )

    $null = New-Item -ItemType Directory -Path $temporaryDirectory -Force

    $batchFile = Join-Path $temporaryDirectory 'initialize.cmd'

    $batchContent = @(
        '@echo off'
        ('call "{0}" -no_logo -arch=x64 -host_arch=x64' -f $VsDevCmd)
        'if errorlevel 1 exit /b %errorlevel%'
        'set'
    )

    try {
        Set-Content -LiteralPath $batchFile -Value $batchContent -Encoding ASCII

        $output = @(
            & $env:ComSpec /d /c "`"$batchFile`"" 2>&1
        )

        $exitCode = $LASTEXITCODE

        if ($exitCode -ne 0) {
            $details = ($output | ForEach-Object { "$_" }) -join [Environment]::NewLine
            throw "VsDevCmd failed with exit code $exitCode. $details"
        }

        foreach ($line in $output) {
            $text = "$line"
            $separator = $text.IndexOf('=')

            if ($separator -le 0) {
                continue
            }

            $name = $text.Substring(0, $separator)
            $value = $text.Substring($separator + 1)

            [Environment]::SetEnvironmentVariable($name, $value, 'Process')
        }
    }
    finally {
        Remove-Item -LiteralPath $temporaryDirectory -Recurse -Force -ErrorAction SilentlyContinue
    }

    if (-not $env:VSCMD_VER) {
        throw 'Visual Studio developer environment was not initialized.'
    }

    if (-not $env:VCToolsInstallDir) {
        throw 'VCToolsInstallDir is missing from the Visual Studio environment.'
    }

    if ($env:VSCMD_ARG_TGT_ARCH -ne 'x64') {
        throw "Unexpected MSVC target architecture: $env:VSCMD_ARG_TGT_ARCH"
    }

    Write-Pass "Visual Studio developer environment loaded: $env:VSCMD_VER"
    Write-Pass 'MSVC target architecture: x64'
}

# ---------------------------------------------------------------------------
# MSVC executable verification
# ---------------------------------------------------------------------------

function Test-MsvcExecutables {
    Write-Info 'Verifying MSVC compiler and linker...'

    $compiler = Find-Executable -Name 'cl.exe'
    $linker = Find-Executable -Name 'link.exe'

    if (-not $compiler) {
        throw 'MSVC compiler cl.exe is not available in the developer environment.'
    }

    if (-not $linker) {
        throw 'MSVC linker link.exe is not available in the developer environment.'
    }

    if (-not $env:VCToolsInstallDir) {
        throw 'VCToolsInstallDir is missing from the Visual Studio environment.'
    }

    $expectedBinDirectory = Join-Path $env:VCToolsInstallDir 'bin\Hostx64\x64'

    $expectedCompiler = Join-Path $expectedBinDirectory 'cl.exe'
    $expectedLinker = Join-Path $expectedBinDirectory 'link.exe'

    $actualCompiler = [IO.Path]::GetFullPath($compiler)
    $actualLinker = [IO.Path]::GetFullPath($linker)

    if (-not [string]::Equals(
        $actualCompiler,
        [IO.Path]::GetFullPath($expectedCompiler),
        [StringComparison]::OrdinalIgnoreCase
    )) {
        throw "The active compiler does not match the selected MSVC x64 toolchain. Expected: $expectedCompiler. Found: $compiler"
    }

    if (-not [string]::Equals(
        $actualLinker,
        [IO.Path]::GetFullPath($expectedLinker),
        [StringComparison]::OrdinalIgnoreCase
    )) {
        throw "The active linker does not match the selected MSVC x64 toolchain. Expected: $expectedLinker. Found: $linker"
    }

    Write-Pass "MSVC compiler found: $compiler"
    Write-Pass "MSVC linker found: $linker"

    # Do not use cl.exe /Bv as a success/failure test.
    # It prints compiler-pass information but can return a nonzero exit code
    # when no source file is supplied.
    #
    # Actual compiler and linker functionality is tested by Test-MsvcBuild.
}

# ---------------------------------------------------------------------------
# Windows SDK
# ---------------------------------------------------------------------------

function Find-WindowsSdk {
    Write-Info 'Verifying the Windows SDK...'

    $sdkRoots = [System.Collections.Generic.List[string]]::new()

    if ($env:WindowsSdkDir) {
        $sdkRoot = $env:WindowsSdkDir.TrimEnd('\')

        if (-not $sdkRoots.Contains($sdkRoot)) {
            $sdkRoots.Add($sdkRoot)
        }
    }

    $standardRoot = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10'

    if (
        (Test-Path -LiteralPath $standardRoot -PathType Container) -and
        -not $sdkRoots.Contains($standardRoot)
    ) {
        $sdkRoots.Add($standardRoot)
    }

    foreach ($root in $sdkRoots) {
        $includeRoot = Join-Path $root 'Include'
        $libraryRoot = Join-Path $root 'Lib'

        if (
            -not (Test-Path -LiteralPath $includeRoot -PathType Container) -or
            -not (Test-Path -LiteralPath $libraryRoot -PathType Container)
        ) {
            continue
        }

        $versions = Get-ChildItem -LiteralPath $includeRoot -Directory -ErrorAction SilentlyContinue |
            Sort-Object Name -Descending

        foreach ($version in $versions) {
            $header = Join-Path $version.FullName 'um\Windows.h'
            $library = Join-Path $libraryRoot "$($version.Name)\um\x64\kernel32.lib"

            if (
                (Test-Path -LiteralPath $header -PathType Leaf) -and
                (Test-Path -LiteralPath $library -PathType Leaf)
            ) {
                $script:WindowsSdkPath = $root

                Write-Pass "Windows SDK found: $root"
                Write-Pass "Windows SDK version: $($version.Name)"

                return
            }
        }
    }

    throw @'
A suitable Windows SDK was not detected.

Open Visual Studio Installer, choose Modify, and install a Windows 10 or
Windows 11 SDK under Desktop development with C++.

The SDK must include Windows.h and the x64 kernel32.lib library.
'@
}

# ---------------------------------------------------------------------------
# Rust build environment
# ---------------------------------------------------------------------------

function Set-RustBuildEnvironment {
    Write-Info 'Configuring process-level Rust MSVC build variables...'

    $env:CC = 'cl.exe'
    $env:CXX = 'cl.exe'

    $env:CC_x86_64_pc_windows_msvc = 'cl.exe'
    $env:CXX_x86_64_pc_windows_msvc = 'cl.exe'

    $env:CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_LINKER = 'link.exe'

    Write-Pass 'Rust MSVC build environment configured for this process.'
}

# ---------------------------------------------------------------------------
# Actual compiler and linker test
# ---------------------------------------------------------------------------

function Test-MsvcBuild {
    Write-Info 'Testing MSVC compilation, linking, and Windows SDK integration...'

    $temporaryDirectory = Join-Path ([IO.Path]::GetTempPath()) (
        'nvim-rust-build-' + [guid]::NewGuid().ToString('N')
    )

    $null = New-Item -ItemType Directory -Path $temporaryDirectory -Force

    $sourceFile = Join-Path $temporaryDirectory 'test.cpp'
    $executable = Join-Path $temporaryDirectory 'test.exe'

    $source = @'
#include <Windows.h>

int main()
{
    return GetCurrentProcessId() == 0 ? 1 : 0;
}
'@

    try {
        Set-Content -LiteralPath $sourceFile -Value $source -Encoding ASCII

        $compiler = Find-Executable -Name 'cl.exe'

        if (-not $compiler) {
            throw 'cl.exe is unavailable.'
        }

        Invoke-NativeCommand `
            -FilePath $compiler `
            -ArgumentList @(
                '/nologo'
                '/EHsc'
                '/W4'
                "/Fe:$executable"
                $sourceFile
            ) `
            -FailureMessage 'MSVC compilation or linking failed.'

        if (-not (Test-Path -LiteralPath $executable -PathType Leaf)) {
            throw 'The MSVC test executable was not produced.'
        }

        & $executable

        $exitCode = $LASTEXITCODE

        if ($exitCode -ne 0) {
            throw "The compiled MSVC test program failed with exit code $exitCode."
        }

        Write-Pass 'MSVC compilation and linking test passed.'
        Write-Pass 'Windows SDK header and library integration passed.'
    }
    finally {
        Remove-Item -LiteralPath $temporaryDirectory -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------

function Show-EnvironmentSummary {
    Write-Section 'Rust development environment summary'

    Write-Host "Rustup:        $script:Rustup"
    Write-Host "Toolchain:     $script:RustToolchain"
    Write-Host "Rust target:   $script:RustTarget"
    Write-Host "MSVC:          $script:VisualStudioPath"
    Write-Host "Windows SDK:   $script:WindowsSdkPath"
    Write-Host "Build target:  x64-pc-windows-msvc"
    Write-Host "Compiler:      $env:CC"
    Write-Host "C++ compiler:  $env:CXX"
    Write-Host "Linker:        $env:CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_LINKER"

    Write-Host ''

    if ($Check) {
        Write-Pass 'Rust and MSVC environment verification completed.'
    }
    elseif ($Update) {
        Write-Pass 'Rust dependencies and stable toolchain update completed.'
    }
    else {
        Write-Pass 'Rust dependencies and MSVC environment are ready.'
    }
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

function Invoke-Main {
    if ($Check -and $Update) {
        throw 'The -Check and -Update options cannot be used together.'
    }

    Write-Host ''
    Write-Info 'Preparing Rust dependencies for nvim-config...'

    if ($Check) {
        Write-Info 'Mode: Check (verification only).'
    }
    elseif ($Update) {
        Write-Info 'Mode: Update (provision missing dependencies and update stable Rust).'
    }
    else {
        Write-Info 'Mode: Install (provision missing dependencies).'
    }

    Test-Platform
    Update-ProcessPath

    Initialize-Rustup
    Initialize-VisualStudio

    Show-EnvironmentSummary
}

try {
    Invoke-Main
}
catch {
    Write-Host ''
    Write-Fail $_.Exception.Message

    if ($_.ScriptStackTrace) {
        Write-Host ''
        Write-Host $_.ScriptStackTrace -ForegroundColor DarkGray
    }

    Write-Host ''

    if ($Check) {
        Write-Info 'Check mode does not install or modify software.'
    }

    if (
        $_.Exception.Message -match 'Visual Studio|MSVC|Windows SDK|VsDevCmd|C\+\+'
    ) {
        Write-Host 'Visual Studio recovery instructions:' -ForegroundColor Yellow
        Write-Host '  1. Open Visual Studio Installer.'
        Write-Host '  2. Select the installed Build Tools instance.'
        Write-Host '  3. Choose Modify.'
        Write-Host '  4. Install Desktop development with C++.'
        Write-Host '  5. Ensure a Windows 10 or Windows 11 SDK is selected.'
        Write-Host ''
        Write-Host "Manual installation: $script:VisualStudioInstallerUrl"
    }

    exit 1
}

