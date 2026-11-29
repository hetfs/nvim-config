# Provision and verify external dependencies for the Neovim PowerShell language pack.
#
# This file is intended to be dot-sourced by bootstrap.ps1.
# Dot-sourcing defines functions only. It does not install anything.
#
# Explicit entry point:
#   Initialize-WinDependPowerShell
#
# Update existing installations:
#   Initialize-WinDependPowerShell -Update
#
# Required external tools:
#   - PowerShell 7+
#   - PowerShell Editor Services (PSES)
#   - PSScriptAnalyzer
#
# Installation policy:
#   - Does not install or update PowerShell itself.
#   - Installs PSES into the current user's LocalAppData directory.
#   - Installs PSScriptAnalyzer for the current user.
#   - Does not change PowerShell execution policies.
#   - Does not modify global module paths.
#   - Does not run automatically during Neovim startup.

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

$script:WinDependPSESRepository = "PowerShell/PowerShellEditorServices"

$script:WinDependPSESBundleRoot = Join-Path `
    $env:LOCALAPPDATA `
    "Programs\PSES\PowerShellEditorServices"

$script:WinDependPSESStartupScript = Join-Path `
    $script:WinDependPSESBundleRoot `
    "PowerShellEditorServices\Start-EditorServices.ps1"

$script:WinDependPSScriptAnalyzerModule = "PSScriptAnalyzer"

$script:WinDependPowerShellMinimumVersion = [version]"7.0.0"

# ---------------------------------------------------------------------------
# PowerShell version
# ---------------------------------------------------------------------------

function Test-WinDependPowerShellVersion {
    [CmdletBinding()]
    param()

    $version = $PSVersionTable.PSVersion

    if ($version -lt $script:WinDependPowerShellMinimumVersion) {
        throw "PowerShell 7 or later is required. Current version: $version"
    }

    Write-Status -Level OK -Message "PowerShell $version verified."
}

# ---------------------------------------------------------------------------
# PowerShell Editor Services
# ---------------------------------------------------------------------------

function Get-WinDependPSESInstallation {
    [CmdletBinding()]
    param()

    if (-not (
        Test-Path `
            -LiteralPath $script:WinDependPSESStartupScript `
            -PathType Leaf
    )) {
        return $null
    }

    return Get-Item -LiteralPath $script:WinDependPSESStartupScript
}

function Install-WinDependPSES {
    [CmdletBinding()]
    param(
        [switch]$Force
    )

    $existingInstallation = Get-WinDependPSESInstallation

    if (-not $Force -and $existingInstallation) {
        Write-Status -Level OK -Message "PowerShell Editor Services is already installed."
        return $script:WinDependPSESBundleRoot
    }

    Write-Status -Level INFO -Message "Resolving the latest stable PSES release."

    $headers = @{
        Accept                 = "application/vnd.github+json"
        "X-GitHub-Api-Version" = "2022-11-28"
        "User-Agent"           = "nvim-config-windows-dependencies"
    }

    $releaseUri = "https://api.github.com/repos/$($script:WinDependPSESRepository)/releases/latest"

    $release = Invoke-RestMethod `
        -Uri $releaseUri `
        -Headers $headers `
        -ErrorAction Stop

    if (-not $release.assets) {
        throw "The latest PSES release contains no downloadable assets."
    }

    $asset = $release.assets |
        Where-Object {
            $_.name -eq "PowerShellEditorServices.zip"
        } |
        Select-Object -First 1

    if (-not $asset) {
        throw "PowerShellEditorServices.zip was not found in the latest PSES release."
    }

    if ([string]::IsNullOrWhiteSpace($asset.browser_download_url)) {
        throw "The PSES release archive does not have a valid download URL."
    }

    Write-Status -Level INFO -Message "Selected PSES release: $($release.tag_name)"

    # Use a unique temporary directory and backup path for this installation.
    $temporaryRoot = Join-Path `
        ([System.IO.Path]::GetTempPath()) `
        ("nvim-powershell-" + [guid]::NewGuid().ToString("N"))

    $archivePath = Join-Path $temporaryRoot "PowerShellEditorServices.zip"
    $stagingPath = Join-Path $temporaryRoot "staging"

    $backupPath = "$($script:WinDependPSESBundleRoot).backup.$([guid]::NewGuid().ToString('N'))"

    $installationMoved = $false
    $newInstallationActivated = $false

    New-Item -ItemType Directory -Path $stagingPath -Force | Out-Null

    try {
        Write-Status -Level INFO -Message "Downloading PSES release archive."

        Invoke-WebRequest `
            -Uri $asset.browser_download_url `
            -OutFile $archivePath `
            -ErrorAction Stop

        if (-not (Test-Path -LiteralPath $archivePath -PathType Leaf)) {
            throw "PSES archive download failed."
        }

        Write-Status -Level INFO -Message "Extracting PSES release archive."

        Expand-Archive `
            -LiteralPath $archivePath `
            -DestinationPath $stagingPath `
            -Force

        $stagedStartupScript = Join-Path `
            $stagingPath `
            "PowerShellEditorServices\Start-EditorServices.ps1"

        if (-not (
            Test-Path `
                -LiteralPath $stagedStartupScript `
                -PathType Leaf
        )) {
            throw "The extracted PSES archive does not contain the expected startup script."
        }

        $parentDirectory = Split-Path `
            -Parent $script:WinDependPSESBundleRoot

        New-Item `
            -ItemType Directory `
            -Path $parentDirectory `
            -Force | Out-Null

        # Preserve the existing installation until the replacement is valid.
        if (Test-Path -LiteralPath $script:WinDependPSESBundleRoot) {
            Move-Item `
                -LiteralPath $script:WinDependPSESBundleRoot `
                -Destination $backupPath `
                -ErrorAction Stop

            $installationMoved = $true
        }

        try {
            Move-Item `
                -LiteralPath $stagingPath `
                -Destination $script:WinDependPSESBundleRoot `
                -ErrorAction Stop

            $newInstallationActivated = $true

            if (-not (Get-WinDependPSESInstallation)) {
                throw "PSES installation verification failed. The startup script is missing."
            }
        }
        catch {
            # Remove an incomplete replacement before restoring the previous one.
            if ($newInstallationActivated -and (
                Test-Path -LiteralPath $script:WinDependPSESBundleRoot
            )) {
                Remove-Item `
                    -LiteralPath $script:WinDependPSESBundleRoot `
                    -Recurse `
                    -Force
            }

            if ($installationMoved -and (
                Test-Path -LiteralPath $backupPath
            )) {
                Move-Item `
                    -LiteralPath $backupPath `
                    -Destination $script:WinDependPSESBundleRoot `
                    -ErrorAction Stop
            }

            throw
        }

        # The replacement is verified. The previous installation is no longer
        # needed, so remove its backup.
        if ($installationMoved -and (
            Test-Path -LiteralPath $backupPath
        )) {
            try {
                Remove-Item `
                    -LiteralPath $backupPath `
                    -Recurse `
                    -Force `
                    -ErrorAction Stop
            }
            catch {
                Write-Status -Level WARN -Message "PSES was installed, but its previous backup could not be removed: $backupPath"
            }
        }

        Write-Status -Level OK -Message "PSES $($release.tag_name) installed."
        Write-Status -Level OK -Message "PSES installation path: $script:WinDependPSESBundleRoot"

        return $script:WinDependPSESBundleRoot
    }
    finally {
        if (Test-Path -LiteralPath $temporaryRoot) {
            Remove-Item `
                -LiteralPath $temporaryRoot `
                -Recurse `
                -Force `
                -ErrorAction SilentlyContinue
        }
    }
}

# ---------------------------------------------------------------------------
# PSScriptAnalyzer
# ---------------------------------------------------------------------------

function Get-WinDependPSScriptAnalyzerInstallation {
    [CmdletBinding()]
    param()

    return Get-Module -ListAvailable `
        -Name $script:WinDependPSScriptAnalyzerModule |
        Sort-Object Version -Descending |
        Select-Object -First 1
}

function Install-WinDependPSScriptAnalyzer {
    [CmdletBinding()]
    param(
        [switch]$Force
    )

    $installedModule = Get-WinDependPSScriptAnalyzerInstallation

    if (-not $Force -and $installedModule) {
        Write-Status -Level OK -Message "PSScriptAnalyzer $($installedModule.Version) is already installed."
        return $installedModule
    }

    $installModuleCommand = Get-Command `
        -Name Install-Module `
        -ErrorAction SilentlyContinue

    if (-not $installModuleCommand) {
        throw "Install-Module is unavailable. Install or repair PowerShellGet before continuing."
    }

    Write-Status -Level INFO -Message "Installing PSScriptAnalyzer for the current user."

    Install-Module `
        -Name $script:WinDependPSScriptAnalyzerModule `
        -Repository PSGallery `
        -Scope CurrentUser `
        -Force `
        -AllowClobber `
        -ErrorAction Stop

    $installedModule = Get-WinDependPSScriptAnalyzerInstallation

    if (-not $installedModule) {
        throw "PSScriptAnalyzer installation verification failed."
    }

    Write-Status -Level OK -Message "PSScriptAnalyzer $($installedModule.Version) installed."

    return $installedModule
}

# ---------------------------------------------------------------------------
# Dependency verification
# ---------------------------------------------------------------------------

function Test-WinDependPowerShellDependencies {
    [CmdletBinding()]
    param()

    $failed = $false

    Write-Status -Level INFO -Message "Checking PowerShell language dependencies."

    try {
        Test-WinDependPowerShellVersion
    }
    catch {
        Write-Status -Level ERROR -Message $_.Exception.Message
        $failed = $true
    }

    if (Get-WinDependPSESInstallation) {
        Write-Status -Level OK -Message "PowerShell Editor Services is available."
    }
    else {
        Write-Status -Level ERROR -Message "PowerShell Editor Services is missing: $script:WinDependPSESBundleRoot"
        $failed = $true
    }

    $module = Get-WinDependPSScriptAnalyzerInstallation

    if ($module) {
        Write-Status -Level OK -Message "PSScriptAnalyzer $($module.Version) is available."
    }
    else {
        Write-Status -Level ERROR -Message "PSScriptAnalyzer is not installed."
        $failed = $true
    }

    if ($failed) {
        throw "One or more PowerShell language dependencies are missing or invalid."
    }

    Write-Status -Level OK -Message "All PowerShell language dependencies are available."
}

# ---------------------------------------------------------------------------
# PowerShell dependency initialization
# ---------------------------------------------------------------------------

function Initialize-WinDependPowerShell {
    [CmdletBinding()]
    param(
        [switch]$Update
    )

    $state = Get-WinDependState

    if (-not $state.Initialized) {
        throw "Core infrastructure has not been initialized. Run Initialize-WinDependCore first."
    }

    # Initialize shared state properties before any dependency steps.
    $stateProperties = @{
        PowerShellEditorServicesPath = $null
        PSScriptAnalyzerVersion       = $null
    }

    foreach ($propertyName in $stateProperties.Keys) {
        if (-not ($state.PSObject.Properties.Name -contains $propertyName)) {
            $state | Add-Member `
                -MemberType NoteProperty `
                -Name $propertyName `
                -Value $stateProperties[$propertyName]
        }
    }

    Invoke-Step -Name "Install and verify PowerShell Editor Services" -Action {
        Test-WinDependPowerShellVersion

        $installationPath = Install-WinDependPSES -Force:$Update

        if (-not (Get-WinDependPSESInstallation)) {
            throw "PowerShell Editor Services verification failed."
        }

        $state.PowerShellEditorServicesPath = $installationPath

        Write-Status -Level OK -Message "PowerShell Editor Services is ready."
    } | Out-Null

    Invoke-Step -Name "Install and verify PSScriptAnalyzer" -Action {
        Test-WinDependPowerShellVersion

        $module = Install-WinDependPSScriptAnalyzer -Force:$Update

        if (-not $module) {
            throw "PSScriptAnalyzer verification failed."
        }

        $state.PSScriptAnalyzerVersion = $module.Version

        Write-Status -Level OK -Message "PSScriptAnalyzer is ready."
    } | Out-Null

    return $state
}

