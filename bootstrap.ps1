
# Bootstrap Windows dependencies for nvim-config.
#
# Usage:
#   .\bootstrap.ps1
#
# Downloads only scripts/windows from GitHub.
# Executes win-depend.ps1 after downloading the scripts.
# Keeps downloaded scripts for subsequent standalone installations.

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

$TempDirectory = Join-Path $env:TEMP 'nvim-config-windows'

$ApiUrl = "https://api.github.com/repos/$Owner/$Repository/contents/$RemoteDirectory?ref=$Branch"

$Headers = @{
    Accept = 'application/vnd.github+json'
    'User-Agent' = 'nvim-config-windows-bootstrap'
}

# ---------------------------------------------------------------------------
# Download Windows scripts
# ---------------------------------------------------------------------------

Write-Host ''
Write-Host '=== NVIM-CONFIG WINDOWS BOOTSTRAP ===' -ForegroundColor Cyan
Write-Host ''

Write-Host 'Preparing Windows scripts directory...' -ForegroundColor Cyan

New-Item -ItemType Directory -Path $TempDirectory -Force |
    Out-Null

Write-Host "Destination: $TempDirectory" -ForegroundColor DarkGray
Write-Host ''

Write-Host 'Retrieving Windows scripts from GitHub...' -ForegroundColor Cyan

$Files = Invoke-RestMethod `
    -Uri $ApiUrl `
    -Headers $Headers `
    -Method Get

if (-not $Files) {
    throw 'GitHub returned an empty Windows scripts directory.'
}

$DownloadedCount = 0

foreach ($File in $Files) {
    if ($File.type -ne 'file' -or $File.name -notlike '*.ps1') {
        continue
    }

    if (-not $File.download_url) {
        Write-Warning "Skipping $($File.name): download URL unavailable."
        continue
    }

    $Destination = Join-Path $TempDirectory $File.name

    Write-Host "Downloading $($File.name)..." -ForegroundColor Cyan

    Invoke-WebRequest `
        -Uri $File.download_url `
        -Headers $Headers `
        -OutFile $Destination `
        -ErrorAction Stop

    if (-not (Test-Path -LiteralPath $Destination -PathType Leaf)) {
        throw "Download verification failed: $($File.name)"
    }

    $DownloadedCount++
}

if ($DownloadedCount -eq 0) {
    throw 'No PowerShell scripts were downloaded.'
}

Write-Host ''
Write-Host "Downloaded $DownloadedCount Windows scripts." -ForegroundColor Green

# ---------------------------------------------------------------------------
# Verify dependency entry point
# ---------------------------------------------------------------------------

$EntryPoint = Join-Path $TempDirectory 'win-depend.ps1'

if (-not (Test-Path -LiteralPath $EntryPoint -PathType Leaf)) {
    throw 'Required entry point win-depend.ps1 was not downloaded.'
}

# ---------------------------------------------------------------------------
# Execute dependency installation
# ---------------------------------------------------------------------------

Write-Host ''
Write-Host '=== INSTALLING WINDOWS DEPENDENCIES ===' -ForegroundColor Cyan
Write-Host ''

& powershell.exe -NoProfile `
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
Write-Host 'Standalone installers remain available for later use.' -ForegroundColor Green
