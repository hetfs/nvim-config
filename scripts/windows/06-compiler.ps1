# Provision and configure the WinLibs GCC/G++ compiler toolchain.
#
# This file is intended to be dot-sourced by win-depend.ps1.
# Dot-sourcing defines functions only. It does not install anything.
#
# Explicit entry point:
#   Initialize-WinDependCompiler
#
# Requirements:
#   - Shared infrastructure from 00-core.ps1
#
# Toolchain:
#   - WinLibs GCC
#   - GCC C compiler (gcc.exe)
#   - G++ C++ compiler (g++.exe)
#
# Environment changes:
#   - PATH changes are process-scoped.
#   - No persistent Windows environment variables are modified.
#
# Shared core functions:
#   Get-WinDependState
#   Get-Application
#   Invoke-WingetInstall
#   Update-ProcessPath
#   Invoke-Step
#   Write-Status

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------------------
# Compiler initialization
# ---------------------------------------------------------------------------

function Initialize-WinDependCompiler {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if (-not $state.Initialized) {
        throw "Core infrastructure has not been initialized. Run Initialize-WinDependCore first."
    }

    # Ensure the shared state exposes the properties used by this module.
    foreach ($property in @(
        "WinLibsRoot",
        "GccPath",
        "GppPath"
    )) {
        if ($state.PSObject.Properties.Name -notcontains $property) {
            $state | Add-Member `
                -MemberType NoteProperty `
                -Name $property `
                -Value $null
        }
    }

    Invoke-Step -Name "Install and configure WinLibs GCC/G++" -Action {

        # -------------------------------------------------------------------
        # Locate an existing GCC installation
        # -------------------------------------------------------------------

        $gccPath = Get-Application -Name "gcc.exe"

        if ([string]::IsNullOrWhiteSpace($gccPath)) {
            Write-Status -Level INFO -Message "WinLibs GCC was not found. Installing WinLibs."

            Invoke-WingetInstall -PackageId $script:WinDependPackages.WinLibs

            Update-ProcessPath

            $gccPath = Get-Application -Name "gcc.exe"
        }

        if ([string]::IsNullOrWhiteSpace($gccPath)) {
            throw "GCC was not found after installing $($script:WinDependPackages.WinLibs)."
        }

        # -------------------------------------------------------------------
        # Determine the WinLibs installation directories
        # -------------------------------------------------------------------

        $compilerBin = Split-Path -Parent $gccPath

        if ([string]::IsNullOrWhiteSpace($compilerBin)) {
            throw "Could not determine the GCC installation directory."
        }

        $compilerBin = [IO.Path]::GetFullPath($compilerBin)
        $winLibsRoot = Split-Path -Parent $compilerBin

        if ([string]::IsNullOrWhiteSpace($winLibsRoot)) {
            throw "Could not determine the WinLibs installation root."
        }

        # -------------------------------------------------------------------
        # Prioritize the selected compiler directory in process PATH
        # -------------------------------------------------------------------

        $normalizedCompilerBin = $compilerBin.TrimEnd(
            [IO.Path]::DirectorySeparatorChar,
            [IO.Path]::AltDirectorySeparatorChar
        )

        $existingEntries = @(
            $env:Path -split [regex]::Escape([IO.Path]::PathSeparator) |
                Where-Object {
                    -not [string]::IsNullOrWhiteSpace($_)
                }
        )

        $remainingEntries = @(
            $existingEntries | Where-Object {
                $entry = $_.Trim().Trim('"')

                if ([string]::IsNullOrWhiteSpace($entry)) {
                    return $false
                }

                try {
                    $normalizedEntry = [IO.Path]::GetFullPath($entry).TrimEnd(
                        [IO.Path]::DirectorySeparatorChar,
                        [IO.Path]::AltDirectorySeparatorChar
                    )

                    -not [string]::Equals(
                        $normalizedEntry,
                        $normalizedCompilerBin,
                        [StringComparison]::OrdinalIgnoreCase
                    )
                }
                catch {
                    # Preserve unrelated PATH entries that cannot be normalized.
                    return $true
                }
            }
        )

        $env:Path = (@($compilerBin) + $remainingEntries) -join [IO.Path]::PathSeparator

        # -------------------------------------------------------------------
        # Resolve compiler executables from the selected installation
        # -------------------------------------------------------------------

        $gccPath = Join-Path $compilerBin "gcc.exe"
        $gppPath = Join-Path $compilerBin "g++.exe"

        if (-not (Test-Path -LiteralPath $gccPath -PathType Leaf)) {
            throw "GCC executable was not found: $gccPath"
        }

        if (-not (Test-Path -LiteralPath $gppPath -PathType Leaf)) {
            throw "G++ executable was not found: $gppPath"
        }

        # -------------------------------------------------------------------
        # Verify GCC
        # -------------------------------------------------------------------

        $gccVersionOutput = @(& $gccPath --version 2>&1)
        $gccExitCode = $LASTEXITCODE

        $gccVersionText = ($gccVersionOutput | ForEach-Object {
            [string]$_
        }) -join " "

        if ($gccExitCode -ne 0) {
            throw "GCC version check failed with exit code ${gccExitCode}. Output: $gccVersionText"
        }

        if ($gccVersionText -notmatch '(?i)^gcc(?:\.exe)?\s+\(.*\)\s+\d+\.\d+') {
            throw "GCC returned an invalid version string. Output: $gccVersionText"
        }

        # -------------------------------------------------------------------
        # Verify G++
        # -------------------------------------------------------------------

        $gppVersionOutput = @(& $gppPath --version 2>&1)
        $gppExitCode = $LASTEXITCODE

        $gppVersionText = ($gppVersionOutput | ForEach-Object {
            [string]$_
        }) -join " "

        if ($gppExitCode -ne 0) {
            throw "G++ version check failed with exit code ${gppExitCode}. Output: $gppVersionText"
        }

        if ($gppVersionText -notmatch '(?i)^g\+\+(?:\.exe)?\s+\(.*\)\s+\d+\.\d+') {
            throw "G++ returned an invalid version string. Output: $gppVersionText"
        }

        # -------------------------------------------------------------------
        # Confirm PATH resolves both compilers to this installation
        # -------------------------------------------------------------------

        $resolvedGcc = Get-Application -Name "gcc.exe"
        $resolvedGpp = Get-Application -Name "g++.exe"

        if ([string]::IsNullOrWhiteSpace($resolvedGcc)) {
            throw "gcc.exe could not be resolved through PATH."
        }

        if ([string]::IsNullOrWhiteSpace($resolvedGpp)) {
            throw "g++.exe could not be resolved through PATH."
        }

        $resolvedGccFullPath = [IO.Path]::GetFullPath($resolvedGcc)
        $resolvedGppFullPath = [IO.Path]::GetFullPath($resolvedGpp)

        $expectedGccFullPath = [IO.Path]::GetFullPath($gccPath)
        $expectedGppFullPath = [IO.Path]::GetFullPath($gppPath)

        if (-not [string]::Equals(
            $resolvedGccFullPath,
            $expectedGccFullPath,
            [StringComparison]::OrdinalIgnoreCase
        )) {
            throw "PATH resolves gcc.exe to an unexpected executable: $resolvedGcc"
        }

        if (-not [string]::Equals(
            $resolvedGppFullPath,
            $expectedGppFullPath,
            [StringComparison]::OrdinalIgnoreCase
        )) {
            throw "PATH resolves g++.exe to an unexpected executable: $resolvedGpp"
        }

        # -------------------------------------------------------------------
        # Update shared dependency state
        # -------------------------------------------------------------------

        $state.WinLibsRoot = $winLibsRoot
        $state.GccPath = $gccPath
        $state.GppPath = $gppPath

        Write-Status -Level OK -Message "WinLibs root: $winLibsRoot"
        Write-Status -Level OK -Message "GCC verified: $gccPath"
        Write-Status -Level OK -Message "G++ verified: $gppPath"
    } | Out-Null

    return $state
}

