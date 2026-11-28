#Requires -Version 7.0

<#
.SYNOPSIS
    Checks and automatically installs Markdown tooling dependencies.

.DESCRIPTION
    Checks for:
      - markdownlint-cli2
      - markdown-toc

    Automatically installs missing dependencies globally through npm.

    Updates PATH only for the current PowerShell process.
    Does not modify persistent Windows environment variables.

.EXAMPLE
    ./scripts/windows/markdown-deps.ps1
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $false

# ============================================================
# Configuration
# ============================================================

$Tools = @(
    @{
        Name        = "markdownlint-cli2"
        Package     = "markdownlint-cli2"
        Description = "Markdown linting"
    }
    @{
        Name        = "markdown-toc"
        Package     = "@frat/markdown-toc"
        Description = "Table of contents generation"
    }
)

# ============================================================
# Helpers
# ============================================================

function Write-Section {
    param(
        [Parameter(Mandatory)]
        [string]$Title
    )

    Write-Host ""
    Write-Host $Title
    Write-Host ("=" * $Title.Length)
}

function Get-ToolCommand {
    param(
        [Parameter(Mandatory)]
        [string]$Name
    )

    return Get-Command $Name -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
}

function Test-MarkdownTool {
    param(
        [Parameter(Mandatory)]
        [string]$Name
    )

    $command = Get-ToolCommand -Name $Name

    if (-not $command) {
        return $false
    }

    try {
        & $command.Source --version *> $null
        return ($LASTEXITCODE -eq 0)
    }
    catch {
        return $false
    }
}

function Get-NpmGlobalPrefix {
    $output = @(& npm.cmd config get prefix --global 2>$null)

    if ($LASTEXITCODE -ne 0 -or $output.Count -eq 0) {
        throw "Unable to determine npm global installation prefix."
    }

    $prefix = ($output -join "").Trim()

    if ([string]::IsNullOrWhiteSpace($prefix)) {
        throw "npm returned an empty global installation prefix."
    }

    return $prefix
}

function Add-NpmGlobalPrefixToPath {
    param(
        [Parameter(Mandatory)]
        [string]$Prefix
    )

    $currentEntries = @(
        $env:PATH -split [regex]::Escape([IO.Path]::PathSeparator)
    )

    $normalizedEntries = foreach ($entry in $currentEntries) {
        if ([string]::IsNullOrWhiteSpace($entry)) {
            continue
        }

        try {
            [IO.Path]::GetFullPath($entry)
        }
        catch {
            $entry
        }
    }

    $normalizedPrefix = [IO.Path]::GetFullPath($Prefix)

    $alreadyPresent = $normalizedEntries |
        Where-Object {
            $_.TrimEnd("\") -ieq $normalizedPrefix.TrimEnd("\")
        }

    if (-not $alreadyPresent) {
        $env:PATH = "$normalizedPrefix$([IO.Path]::PathSeparator)$env:PATH"
    }
}

function Install-MarkdownTool {
    param(
        [Parameter(Mandatory)]
        [string]$Package
    )

    Write-Host "Installing $Package ..." -ForegroundColor Cyan

    & npm.cmd install --global $Package

    if ($LASTEXITCODE -ne 0) {
        throw "npm installation failed for package: $Package"
    }
}

# ============================================================
# Main
# ============================================================

Write-Section "Markdown dependencies"

# Windows requirement.
if (-not $IsWindows) {
    Write-Host "This script is intended for Windows." -ForegroundColor Red
    exit 1
}

# Resolve npm.
$npm = Get-Command npm.cmd -CommandType Application -ErrorAction SilentlyContinue

if (-not $npm) {
    Write-Host "[ERROR] npm.cmd was not found." -ForegroundColor Red
    Write-Host "Install Node.js and npm before running this script."
    exit 1
}

# Resolve global npm prefix once.
$npmPrefix = $null

$results = foreach ($tool in $Tools) {
    $name = $tool.Name
    $package = $tool.Package
    $description = $tool.Description

    if (Test-MarkdownTool -Name $name) {
        [PSCustomObject]@{
            Name   = $name
            Status = "AVAILABLE"
            Detail = $description
        }

        continue
    }

    try {
        if (-not $npmPrefix) {
            $npmPrefix = Get-NpmGlobalPrefix
            Add-NpmGlobalPrefixToPath -Prefix $npmPrefix
        }

        Install-MarkdownTool -Package $package

        # Ensure the npm global executable directory is available.
        Add-NpmGlobalPrefixToPath -Prefix $npmPrefix

        if (-not (Test-MarkdownTool -Name $name)) {
            throw "Installation completed, but '$name' could not be verified."
        }

        [PSCustomObject]@{
            Name   = $name
            Status = "INSTALLED"
            Detail = $description
        }
    }
    catch {
        [PSCustomObject]@{
            Name   = $name
            Status = "FAILED"
            Detail = $_.Exception.Message
        }
    }
}

# ============================================================
# Results
# ============================================================

Write-Section "Results"

foreach ($result in $results) {
    $color = switch ($result.Status) {
        "AVAILABLE" { "Green" }
        "INSTALLED" { "Cyan" }
        "FAILED"    { "Red" }
    }

    Write-Host "[$($result.Status)] $($result.Name): $($result.Detail)" `
        -ForegroundColor $color
}

# ============================================================
# Summary
# ============================================================

$available = @($results | Where-Object Status -eq "AVAILABLE").Count
$installed = @($results | Where-Object Status -eq "INSTALLED").Count
$failed = @($results | Where-Object Status -eq "FAILED").Count

Write-Section "Summary"

Write-Host "Checked:   $($results.Count)"
Write-Host "Available: $available"
Write-Host "Installed: $installed"
Write-Host "Failed:    $failed"

if ($failed -gt 0) {
    Write-Host ""
    Write-Host "Some Markdown dependencies could not be installed or verified." `
        -ForegroundColor Red

    exit 1
}

Write-Host ""
Write-Host "All Markdown dependencies are ready." -ForegroundColor Green
exit 0

