# Bootstrap Windows dependencies for nvim-config.
#
# Usage:
#   .\bootstrap.ps1
#
# Requirements:
#   Windows.
#   PowerShell 7 or later for dependency installation.
#   Internet connection.
#
# Downloads only top-level PowerShell scripts from scripts/windows.
# Executes win-depend.ps1 using PowerShell 7.
# Retains downloaded scripts for subsequent standalone installations.

[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

$Owner = 'hetfs'
$Repository = 'nvim-config'
$Branch = 'main'
$RemoteDirectory = 'scripts/windows'

if ($env:OS -ne 'Windows_NT') {
    throw 'This bootstrap script supports Windows only.'
}

if ([string]::IsNullOrWhiteSpace($env:TEMP)) {
    throw 'The TEMP environment variable is not set.'
}

$TempDirectory = Join-Path $env:TEMP 'nvim-config-windows'

$StagingDirectory = Join-Path $env:TEMP (
    'nvim-config-windows-' + [guid]::NewGuid().ToString('N')
)

# Build the GitHub API URL safely.

$ApiUrl = 'https://api.github.com/repos/{0}/{1}/contents/{2}?ref={3}' -f `
    $Owner, $Repository, $RemoteDirectory, $Branch

$Headers = @{
    Accept                  = 'application/vnd.github+json'
    'X-GitHub-Api-Version' = '2022-11-28'
    'User-Agent'            = 'nvim-config-windows-bootstrap'
}

# Track files downloaded during this run.

$DownloadedFiles = [System.Collections.Generic.List[string]]::new()

# ---------------------------------------------------------------------------
# Verify PowerShell 7
# ---------------------------------------------------------------------------

Write-Host ''
Write-Host '=== NVIM-CONFIG WINDOWS BOOTSTRAP ===' -ForegroundColor Cyan
Write-Host ''

Write-Host 'Checking PowerShell 7...' -ForegroundColor Cyan

$PowerShell7 = Get-Command pwsh.exe `
    -CommandType Application `
    -ErrorAction SilentlyContinue

if ($null -eq $PowerShell7) {
    throw @'
PowerShell 7 or later is required.

Install PowerShell 7 and make sure pwsh.exe is available in PATH.

Download:
https://learn.microsoft.com/powershell/scripting/install/installing-powershell-on-windows
'@
}

$VersionOutput = @(
    & $PowerShell7.Source -NoProfile -Command `
        '$PSVersionTable.PSVersion.ToString()'
)

$VersionExitCode = $LASTEXITCODE
$VersionText = ($VersionOutput -join '').Trim()

if ($VersionExitCode -ne 0 -or
    [string]::IsNullOrWhiteSpace($VersionText)) {
    throw 'Unable to determine the installed PowerShell 7 version.'
}

try {
    $PowerShellVersion = [version]$VersionText
}
catch {
    throw "Invalid PowerShell version returned: $VersionText"
}

if ($PowerShellVersion.Major -lt 7) {
    throw "PowerShell 7 or later is required. Detected: $PowerShellVersion"
}

Write-Host "PowerShell $PowerShellVersion verified." -ForegroundColor Green
Write-Host "Executable: $($PowerShell7.Source)" -ForegroundColor DarkGray

# ---------------------------------------------------------------------------
# Prepare staging directory
# ---------------------------------------------------------------------------

Write-Host ''
Write-Host 'Preparing download directory...' -ForegroundColor Cyan

New-Item `
    -ItemType Directory `
    -Path $StagingDirectory `
    -Force |
    Out-Null

Write-Host "Staging: $StagingDirectory" -ForegroundColor DarkGray

# ---------------------------------------------------------------------------
# Retrieve Windows scripts from GitHub
# ---------------------------------------------------------------------------

Write-Host ''
Write-Host 'Retrieving Windows scripts from GitHub...' -ForegroundColor Cyan

try {
    # Assign directly to preserve the array returned by Invoke-RestMethod.
    # Do not wrap this command in @(...), which can create a nested array
    # when the response is already an array.

    $Files = Invoke-RestMethod `
        -Uri $ApiUrl `
        -Headers $Headers `
        -Method Get `
        -ErrorAction Stop
}
catch {
    throw "Unable to retrieve the Windows scripts directory from GitHub. $($_.Exception.Message)"
}

# Normalize single-item responses without nesting existing arrays.

if ($null -eq $Files) {
    throw 'GitHub returned an empty Windows scripts directory.'
}

if ($Files -isnot [array]) {
    $Files = @($Files)
}

if ($Files.Count -eq 0) {
    throw 'GitHub returned an empty Windows scripts directory.'
}

Write-Host "GitHub directory entries: $($Files.Count)" -ForegroundColor DarkGray

# ---------------------------------------------------------------------------
# Validate and download top-level PowerShell scripts
# ---------------------------------------------------------------------------

foreach ($File in $Files) {

    # Verify the API response has the properties we need.

    if ($null -eq $File -or
        $null -eq $File.PSObject.Properties['type'] -or
        $null -eq $File.PSObject.Properties['name']) {
        throw 'GitHub returned an unexpected directory listing.'
    }

    # Download only top-level PowerShell files.

    if ($File.type -ne 'file' -or $File.name -notlike '*.ps1') {
        continue
    }

    $FileName = [string]$File.name

    if ([string]::IsNullOrWhiteSpace($FileName)) {
        throw 'GitHub returned a file with an invalid name.'
    }

    # Prevent unexpected paths from escaping the staging directory.

    if ([System.IO.Path]::GetFileName($FileName) -ne $FileName -or
        $FileName -in @('.', '..')) {
        throw "Invalid script filename returned by GitHub: $FileName"
    }

    if ($null -eq $File.PSObject.Properties['download_url'] -or
        [string]::IsNullOrWhiteSpace([string]$File.download_url)) {
        throw "Download URL unavailable for $FileName."
    }

    # Accept only HTTPS downloads from GitHub's raw content host.

    $DownloadUri = $null

    if (-not [uri]::TryCreate(
        [string]$File.download_url,
        [System.UriKind]::Absolute,
        [ref]$DownloadUri
    )) {
        throw "Invalid download URL returned for $FileName."
    }

    if ($DownloadUri.Scheme -ne 'https' -or
        $DownloadUri.Host -ne 'raw.githubusercontent.com') {
        throw "Unexpected download host for $FileName`: $($DownloadUri.Host)"
    }

    $Destination = Join-Path $StagingDirectory $FileName

    Write-Host "Downloading $FileName..." -ForegroundColor Cyan

    try {
        Invoke-WebRequest `
            -Uri $DownloadUri.AbsoluteUri `
            -Headers $Headers `
            -OutFile $Destination `
            -ErrorAction Stop
    }
    catch {
        throw "Failed to download $FileName. $($_.Exception.Message)"
    }

    if (-not (Test-Path -LiteralPath $Destination -PathType Leaf)) {
        throw "Download verification failed: $FileName"
    }

    $DownloadedFile = Get-Item -LiteralPath $Destination

    if ($DownloadedFile.Length -eq 0) {
        throw "Downloaded file is empty: $FileName"
    }

    $DownloadedFiles.Add($FileName)

    Write-Host "Downloaded: $FileName" -ForegroundColor Green
}

# ---------------------------------------------------------------------------
# Verify dependency entry point
# ---------------------------------------------------------------------------

if (-not ($DownloadedFiles -contains 'win-depend.ps1')) {
    throw 'Required entry point win-depend.ps1 was not downloaded.'
}

$StagedEntryPoint = Join-Path $StagingDirectory 'win-depend.ps1'

if (-not (Test-Path -LiteralPath $StagedEntryPoint -PathType Leaf)) {
    throw 'The staged win-depend.ps1 file could not be found.'
}

if ((Get-Item -LiteralPath $StagedEntryPoint).Length -eq 0) {
    throw 'The staged win-depend.ps1 file is empty.'
}

Write-Host ''
Write-Host "Downloaded $($DownloadedFiles.Count) Windows scripts." `
    -ForegroundColor Green

Write-Host 'Dependency entry point verified.' -ForegroundColor Green

# ---------------------------------------------------------------------------
# Synchronize retained scripts directory
# ---------------------------------------------------------------------------

Write-Host ''
Write-Host 'Updating retained Windows scripts...' -ForegroundColor Cyan

New-Item `
    -ItemType Directory `
    -Path $TempDirectory `
    -Force |
    Out-Null

# Replace downloaded scripts only after all downloads have succeeded.

foreach ($FileName in $DownloadedFiles) {

    $Source = Join-Path $StagingDirectory $FileName
    $Destination = Join-Path $TempDirectory $FileName

    Copy-Item `
        -LiteralPath $Source `
        -Destination $Destination `
        -Force `
        -ErrorAction Stop
}

# Remove obsolete top-level PowerShell scripts from previous downloads.

$CurrentScripts = @(
    Get-ChildItem `
        -LiteralPath $TempDirectory `
        -Filter '*.ps1' `
        -File
)

foreach ($OldScript in $CurrentScripts) {
    if (-not ($DownloadedFiles -contains $OldScript.Name)) {
        Remove-Item `
            -LiteralPath $OldScript.FullName `
            -Force `
            -ErrorAction Stop
    }
}

# Verify the retained dependency entry point.

$EntryPoint = Join-Path $TempDirectory 'win-depend.ps1'

if (-not (Test-Path -LiteralPath $EntryPoint -PathType Leaf)) {
    throw 'The retained win-depend.ps1 file could not be found.'
}

if ((Get-Item -LiteralPath $EntryPoint).Length -eq 0) {
    throw 'The retained win-depend.ps1 file is empty.'
}

Write-Host 'Retained scripts directory updated.' -ForegroundColor Green
Write-Host "Destination: $TempDirectory" -ForegroundColor DarkGray

# ---------------------------------------------------------------------------
# Execute dependency installation using PowerShell 7
# ---------------------------------------------------------------------------

Write-Host ''
Write-Host '=== INSTALLING WINDOWS DEPENDENCIES ===' -ForegroundColor Cyan
Write-Host ''

Write-Host "PowerShell: $($PowerShell7.Source)" -ForegroundColor DarkGray
Write-Host "Entry point: $EntryPoint" -ForegroundColor DarkGray
Write-Host ''

& $PowerShell7.Source `
    -NoProfile `
    -ExecutionPolicy Bypass `
    -File $EntryPoint

$ExitCode = $LASTEXITCODE

if ($ExitCode -ne 0) {
    throw "Windows dependency provisioning failed with exit code $ExitCode."
}

# ---------------------------------------------------------------------------
# Final report
# ---------------------------------------------------------------------------

Write-Host ''
Write-Host '=== BOOTSTRAP COMPLETED ===' -ForegroundColor Green
Write-Host ''

Write-Host 'Windows dependencies initialized successfully.' -ForegroundColor Green

Write-Host ''
Write-Host 'Downloaded scripts retained at:' -ForegroundColor Cyan
Write-Host $TempDirectory -ForegroundColor White

Write-Host ''
Write-Host 'Standalone installers remain available for later use.' `
    -ForegroundColor Green

Write-Host ''

# ---------------------------------------------------------------------------
# Cleanup
# ---------------------------------------------------------------------------

if (Test-Path -LiteralPath $StagingDirectory) {
    Remove-Item `
        -LiteralPath $StagingDirectory `
        -Recurse `
        -Force `
        -ErrorAction SilentlyContinue
}
