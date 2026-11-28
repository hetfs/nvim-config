# Install nvim-config on Windows.
# Run from PowerShell 7.
#
# The repository is cloned and validated before existing directories
# are changed.
#
# Existing directories are renamed, not copied.
# Only one backup is retained for each directory.
# Git metadata is removed before activation so the user can initialize
# their own Git repository later.
#
# Usage:
#   .\install.ps1
#   .\install.ps1 -SkipRuntimeDataBackup
#   .\install.ps1 -Repository "https://github.com/hetfs/nvim-config.git"

[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()]
    [string]$Repository = "https://github.com/hetfs/nvim-config.git",

    [switch]$SkipRuntimeDataBackup
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------------------
# Installation paths.
# ---------------------------------------------------------------------------

$root = $env:LOCALAPPDATA

if ([string]::IsNullOrWhiteSpace($root)) {
    throw "LOCALAPPDATA is not set."
}

if (-not (Test-Path -LiteralPath $root -PathType Container)) {
    throw "LOCALAPPDATA is not an existing directory: $root"
}

$config = Join-Path $root "nvim"
$configBackup = Join-Path $root "nvim.bak"

$data = Join-Path $root "nvim-data"
$dataBackup = Join-Path $root "nvim-data.bak"

# Unique staging directory; backup names remain fixed.
$staging = Join-Path $root "nvim-install-$([guid]::NewGuid().ToString('N'))"

$lockPath = Join-Path $root "nvim-install.lock"
$lockStream = $null

# ---------------------------------------------------------------------------
# Helper functions.
# ---------------------------------------------------------------------------

function Test-CommandAvailable {
    param(
        [Parameter(Mandatory)]
        [string]$Name
    )

    return $null -ne (
        Get-Command $Name -ErrorAction SilentlyContinue
    )
}

function Invoke-NativeCommand {
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        [string[]]$Arguments,

        [Parameter(Mandatory)]
        [string]$FailureMessage
    )

    & $Name @Arguments

    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0) {
        throw "$FailureMessage Exit code: $exitCode."
    }
}

function Remove-ExistingBackup {
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    if (Test-Path -LiteralPath $Path) {
        Write-Host "Removing previous backup: $Path"

        Remove-Item `
            -LiteralPath $Path `
            -Recurse `
            -Force

        if (Test-Path -LiteralPath $Path) {
            throw "Could not remove previous backup: $Path"
        }
    }
}

# ---------------------------------------------------------------------------
# Installation lock.
# Prevent concurrent installer executions.
# ---------------------------------------------------------------------------

try {
    $lockStream = [System.IO.File]::Open(
        $lockPath,
        [System.IO.FileMode]::OpenOrCreate,
        [System.IO.FileAccess]::ReadWrite,
        [System.IO.FileShare]::None
    )
}
catch {
    throw "Another installation may already be running, or the installation lock cannot be acquired: $lockPath"
}

try {

    # -----------------------------------------------------------------------
    # Preflight checks.
    # -----------------------------------------------------------------------

    foreach ($commandName in @("git", "nvim")) {
        if (-not (Test-CommandAvailable -Name $commandName)) {
            throw "Required command '$commandName' was not found."
        }
    }

    $nvimVersionOutput = & nvim --version
    $nvimVersionExitCode = $LASTEXITCODE

    if ($nvimVersionExitCode -ne 0) {
        throw "Could not determine the installed Neovim version."
    }

    $versionLine = $nvimVersionOutput |
        Select-Object -First 1

    if ($versionLine -notmatch 'NVIM v(?<version>\d+\.\d+\.\d+)') {
        throw "Could not parse the Neovim version: $versionLine"
    }

    $installedVersion = [version]$Matches.version

    if ($installedVersion -lt [version]"0.12.0") {
        throw "Neovim 0.12.0 or later is required. Detected: $installedVersion"
    }

    if (Test-Path -LiteralPath $config -PathType Leaf) {
        throw "The configuration path is a file, not a directory: $config"
    }

    if (
        -not $SkipRuntimeDataBackup -and
        (Test-Path -LiteralPath $data -PathType Leaf)
    ) {
        throw "The runtime-data path is a file, not a directory: $data"
    }

    if (Test-Path -LiteralPath $staging) {
        throw "Staging directory already exists: $staging"
    }

    Write-Host "Repository: $Repository"
    Write-Host "Neovim version: $installedVersion"
    Write-Host "Install target: $config"
    Write-Host "Configuration backup: $configBackup"

    if ($SkipRuntimeDataBackup) {
        Write-Host "Runtime-data backup: skipped"
    }
    else {
        Write-Host "Runtime-data backup: $dataBackup"
    }

    # -----------------------------------------------------------------------
    # Step 1: Clone into a temporary staging directory.
    # -----------------------------------------------------------------------

    Write-Host "`n[1/4] Cloning repository..."

    Invoke-NativeCommand `
        -Name "git" `
        -Arguments @(
            "clone",
            "--depth",
            "1",
            "--",
            $Repository,
            $staging
        ) `
        -FailureMessage "Git clone failed. Existing configuration and backups were not changed."

    # -----------------------------------------------------------------------
    # Step 2: Validate the cloned repository.
    # -----------------------------------------------------------------------

    Write-Host "`n[2/4] Validating cloned repository..."

    $initFile = Join-Path $staging "init.lua"
    $gitDirectory = Join-Path $staging ".git"

    if (-not (Test-Path -LiteralPath $initFile -PathType Leaf)) {
        throw "The cloned repository is missing init.lua."
    }

    if (-not (Test-Path -LiteralPath $gitDirectory -PathType Container)) {
        throw "The cloned repository is missing its .git directory."
    }

    Write-Host "Repository structure validated."

    # Remove Git metadata before touching existing directories.
    Write-Host "Removing cloned Git metadata..."

    Remove-Item `
        -LiteralPath $gitDirectory `
        -Recurse `
        -Force

    if (Test-Path -LiteralPath $gitDirectory) {
        throw "Could not remove Git metadata from the staged configuration."
    }

    Write-Host "Git metadata removed."

    # -----------------------------------------------------------------------
    # Step 3: Replace previous backups and rename existing directories.
    # -----------------------------------------------------------------------

    Write-Host "`n[3/4] Preparing backups..."

    # Remove the previous configuration backup.
    # This ensures only one nvim.bak is retained.
    Remove-ExistingBackup -Path $configBackup

    # Remove the previous runtime-data backup only when runtime-data
    # backup is enabled.
    if (-not $SkipRuntimeDataBackup) {
        Remove-ExistingBackup -Path $dataBackup
    }

    $configMoved = $false
    $dataMoved = $false
    $newConfigActivated = $false

    try {

        # Required: rename the existing configuration.
        if (Test-Path -LiteralPath $config -PathType Container) {
            Move-Item `
                -LiteralPath $config `
                -Destination $configBackup

            $configMoved = $true

            Write-Host "Configuration renamed:"
            Write-Host "  $config"
            Write-Host "  -> $configBackup"
        }

        # Optional but recommended: rename runtime data.
        if (
            -not $SkipRuntimeDataBackup -and
            (Test-Path -LiteralPath $data -PathType Container)
        ) {
            Move-Item `
                -LiteralPath $data `
                -Destination $dataBackup

            $dataMoved = $true

            Write-Host "Runtime data renamed:"
            Write-Host "  $data"
            Write-Host "  -> $dataBackup"
        }

        # -------------------------------------------------------------------
        # Step 4: Activate the new configuration.
        # -------------------------------------------------------------------

        Write-Host "`n[4/4] Installing configuration..."

        Move-Item `
            -LiteralPath $staging `
            -Destination $config

        $newConfigActivated = $true

        if (Test-Path -LiteralPath (Join-Path $config ".git")) {
            throw "Git metadata unexpectedly exists in the installed configuration."
        }

    }
    catch {
        $installationError = $_

        Write-Warning "Installation failed. Attempting to restore the previous directories."

        # Move the failed installation back to staging so it can be
        # cleaned up by the outer finally block.
        if (
            $newConfigActivated -and
            (Test-Path -LiteralPath $config)
        ) {
            try {
                Move-Item `
                    -LiteralPath $config `
                    -Destination $staging
            }
            catch {
                Write-Warning "Could not move the failed installation out of the target: $($_.Exception.Message)"
            }
        }

        # Restore the previous configuration.
        if (
            $configMoved -and
            (Test-Path -LiteralPath $configBackup) -and
            -not (Test-Path -LiteralPath $config)
        ) {
            try {
                Move-Item `
                    -LiteralPath $configBackup `
                    -Destination $config

                Write-Host "Previous configuration restored."
            }
            catch {
                Write-Warning "Could not restore the previous configuration: $($_.Exception.Message)"
            }
        }

        # Restore previous runtime data.
        if (
            $dataMoved -and
            (Test-Path -LiteralPath $dataBackup) -and
            -not (Test-Path -LiteralPath $data)
        ) {
            try {
                Move-Item `
                    -LiteralPath $dataBackup `
                    -Destination $data

                Write-Host "Previous runtime data restored."
            }
            catch {
                Write-Warning "Could not restore previous runtime data: $($_.Exception.Message)"
            }
        }

        throw $installationError
    }

    # -----------------------------------------------------------------------
    # Installation completed.
    # -----------------------------------------------------------------------

    Write-Host "`nNeovim configuration installed successfully." -ForegroundColor Green
    Write-Host "Configuration: $config"

    if (Test-Path -LiteralPath $configBackup) {
        Write-Host "Previous configuration backup: $configBackup"
    }

    if (Test-Path -LiteralPath $dataBackup) {
        Write-Host "Previous runtime-data backup: $dataBackup"
    }

    Write-Host "Git metadata: removed"
    Write-Host "`nStart Neovim!"
    Write-Host "Run: nvim" -ForegroundColor Green

}
finally {

    # Remove any incomplete staging directory.
    if (Test-Path -LiteralPath $staging) {
        try {
            Remove-Item `
                -LiteralPath $staging `
                -Recurse `
                -Force
        }
        catch {
            Write-Warning "Could not remove temporary staging directory: $staging"
        }
    }

    # Release the exclusive installation lock.
    if ($null -ne $lockStream) {
        $lockStream.Dispose()
        $lockStream = $null
    }
}

