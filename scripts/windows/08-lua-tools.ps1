# Provision and verify Lua development tools.
#
# This file is intended to be dot-sourced by bootstrap.ps1.
# Dot-sourcing defines functions only. It does not install anything.
#
# Explicit entry point:
#   Initialize-WinDependLuaTools
#
# Requirements:
#   - Shared infrastructure from 00-core.ps1
#   - Python initialized by Initialize-WinDependPython
#
# Tools:
#   - StyLua
#
# Shared core functions:
#   Get-WinDependState
#   Get-Application
#   Update-ProcessPath
#   Invoke-Step
#   Write-Status

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------------------
# Shared state helper
# ---------------------------------------------------------------------------

function Set-WinDependLuaToolsStateProperty {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [AllowNull()]
        [object]$Value
    )

    $state = Get-WinDependState

    if ($null -eq $state) {
        throw "WinDepend shared state is unavailable."
    }

    $property = $state.PSObject.Properties[$Name]

    if ($null -eq $property) {
        Add-Member `
            -InputObject $state `
            -MemberType NoteProperty `
            -Name $Name `
            -Value $Value
    }
    else {
        $property.Value = $Value
    }
}

# ---------------------------------------------------------------------------
# Lua tools initialization
# ---------------------------------------------------------------------------

function Initialize-WinDependLuaTools {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if (-not $state.Initialized) {
        throw "Core infrastructure has not been initialized. Run Initialize-WinDependCore first."
    }

    # Initialize state properties without reading potentially missing ones.
    Set-WinDependLuaToolsStateProperty `
        -Name "StyLuaPath" `
        -Value $null

    Set-WinDependLuaToolsStateProperty `
        -Name "StyLuaVersion" `
        -Value $null

    Invoke-Step -Name "Install and verify StyLua" -Action {

        # -------------------------------------------------------------------
        # Verify Python prerequisite
        # -------------------------------------------------------------------

        $pythonPath = $state.PythonPath

        if ([string]::IsNullOrWhiteSpace($pythonPath) -or
            -not (Test-Path -LiteralPath $pythonPath -PathType Leaf)) {
            throw "Python is unavailable. Run Initialize-WinDependPython first."
        }

        # -------------------------------------------------------------------
        # Upgrade pip
        # -------------------------------------------------------------------

        Write-Status -Level INFO -Message "Upgrade Python package installer."

        $pipOutput = @(
            & $pythonPath -m pip install --upgrade pip 2>&1
        )

        $pipExitCode = $LASTEXITCODE

        if ($pipExitCode -ne 0) {
            $pipText = ($pipOutput | ForEach-Object {
                [string]$_
            }) -join "`n"

            throw "Upgrading pip failed with exit code ${pipExitCode}. Output: $pipText"
        }

        # -------------------------------------------------------------------
        # Install StyLua
        # -------------------------------------------------------------------

        Write-Status -Level INFO -Message "Install StyLua from its GitHub repository."

        $installOutput = @(
            & $pythonPath -m pip install --upgrade "git+https://github.com/johnnymorganz/stylua" 2>&1
        )

        $installExitCode = $LASTEXITCODE

        if ($installExitCode -ne 0) {
            $installText = ($installOutput | ForEach-Object {
                [string]$_
            }) -join "`n"

            throw "Installing StyLua failed with exit code ${installExitCode}. Output: $installText"
        }

        # -------------------------------------------------------------------
        # Refresh process PATH
        # -------------------------------------------------------------------

        Update-ProcessPath

        # -------------------------------------------------------------------
        # Locate StyLua
        # -------------------------------------------------------------------

        $styLuaPath = Get-Application -Name "stylua.exe"

        if ([string]::IsNullOrWhiteSpace($styLuaPath)) {
            $styLuaPath = Get-Application -Name "stylua"
        }

        if ([string]::IsNullOrWhiteSpace($styLuaPath)) {
            throw "StyLua was installed but its executable could not be found."
        }

        if (-not (Test-Path -LiteralPath $styLuaPath -PathType Leaf)) {
            throw "StyLua executable was not found: $styLuaPath"
        }

        # -------------------------------------------------------------------
        # Verify StyLua and extract its version
        # -------------------------------------------------------------------

        $versionOutput = @(& $styLuaPath --version 2>&1)
        $versionExitCode = $LASTEXITCODE

        $versionText = ($versionOutput | ForEach-Object {
            [string]$_
        }) -join " "

        if ($versionExitCode -ne 0) {
            throw "StyLua version check failed with exit code ${versionExitCode}. Output: $versionText"
        }

        if ($versionText -notmatch '^stylua\s+(?<Version>\d+\.\d+\.\d+)') {
            throw "StyLua returned an invalid version string. Output: $versionText"
        }

        $styLuaVersion = $Matches.Version

        # -------------------------------------------------------------------
        # Update shared dependency state
        # -------------------------------------------------------------------

        Set-WinDependLuaToolsStateProperty `
            -Name "StyLuaPath" `
            -Value $styLuaPath

        Set-WinDependLuaToolsStateProperty `
            -Name "StyLuaVersion" `
            -Value $styLuaVersion

        Write-Status -Level OK -Message "StyLua verified: $versionText"
        Write-Status -Level OK -Message "Executable: $styLuaPath"
    } | Out-Null

    return $state
}

