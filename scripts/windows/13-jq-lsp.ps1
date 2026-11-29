# Install and verify jq-lsp for Windows x64.
#
# This file is intended to be dot-sourced by bootstrap.ps1.
# Dot-sourcing defines functions only. Installation runs through
# Initialize-WinDependJqLsp.

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$script:WinDependJqLspVersion = "0.1.19"
$script:WinDependJqLspArchiveName = "jq-lsp_$($script:WinDependJqLspVersion)_windows_amd64.zip"
$script:WinDependJqLspDownloadUrl = "https://github.com/wader/jq-lsp/releases/download/v$($script:WinDependJqLspVersion)/$($script:WinDependJqLspArchiveName)"
$script:WinDependJqLspExpectedHash = "c3fa28c183d9bc964ae036aec4781b2a8ed98c9a297ee0cf63019a3febc0d865"

function Add-WinDependJqLspPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Directory
    )

    if (-not (Test-Path -LiteralPath $Directory -PathType Container)) {
        throw "jq-lsp installation directory does not exist: $Directory"
    }

    $normalizedDirectory = [System.IO.Path]::GetFullPath($Directory).TrimEnd("\")
    $pathSeparator = [System.IO.Path]::PathSeparator

    # Update persistent user PATH.
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")

    $userEntries = @(
        $userPath -split [regex]::Escape([string]$pathSeparator) |
            ForEach-Object { $_.Trim() } |
            Where-Object { $_ }
    )

    $alreadyInUserPath = $false

    foreach ($entry in $userEntries) {
        try {
            $normalizedEntry = [System.IO.Path]::GetFullPath($entry).TrimEnd("\")

            if ($normalizedEntry -ieq $normalizedDirectory) {
                $alreadyInUserPath = $true
                break
            }
        }
        catch {
            # Ignore malformed PATH entries while checking for a match.
        }
    }

    if (-not $alreadyInUserPath) {
        $newUserPath = (@($userEntries) + $normalizedDirectory) -join $pathSeparator
        [Environment]::SetEnvironmentVariable("Path", $newUserPath, "User")

        Write-Status -Level OK -Message "Added jq-lsp to the persistent user PATH."
    }

    # Update current process PATH.
    $sessionEntries = @(
        $env:PATH -split [regex]::Escape([string]$pathSeparator) |
            ForEach-Object { $_.Trim() } |
            Where-Object { $_ }
    )

    $alreadyInSessionPath = $false

    foreach ($entry in $sessionEntries) {
        try {
            $normalizedEntry = [System.IO.Path]::GetFullPath($entry).TrimEnd("\")

            if ($normalizedEntry -ieq $normalizedDirectory) {
                $alreadyInSessionPath = $true
                break
            }
        }
        catch {
            # Ignore malformed PATH entries while checking for a match.
        }
    }

    if (-not $alreadyInSessionPath) {
        $env:PATH = (@($normalizedDirectory) + $sessionEntries) -join $pathSeparator
    }
}

function Install-WinDependJqLsp {
    [CmdletBinding()]
    param()

    if (-not $env:LOCALAPPDATA) {
        throw "LOCALAPPDATA is not defined. Cannot determine the installation directory."
    }

    $installDirectory = Join-Path $env:LOCALAPPDATA "Programs\jq-lsp"
    $installedBinary = Join-Path $installDirectory "jq-lsp.exe"

    $tempDirectory = Join-Path (
        [System.IO.Path]::GetTempPath()
    ) ("jq-lsp-install-" + [guid]::NewGuid().ToString("N"))

    $archivePath = Join-Path $tempDirectory $script:WinDependJqLspArchiveName
    $extractDirectory = Join-Path $tempDirectory "extracted"
    $stagedBinary = Join-Path $tempDirectory "jq-lsp.exe"

    try {
        Write-Status -Level INFO -Message "Installing jq-lsp $($script:WinDependJqLspVersion) for Windows x64."

        # Use a unique temporary directory so concurrent runs do not collide.
        New-Item -ItemType Directory -Path $tempDirectory -Force |
            Out-Null

        # Download the pinned release archive.
        Write-Status -Level INFO -Message "Downloading $($script:WinDependJqLspArchiveName)."

        Invoke-WebRequest `
            -Uri $script:WinDependJqLspDownloadUrl `
            -OutFile $archivePath `
            -ErrorAction Stop

        if (-not (Test-Path -LiteralPath $archivePath -PathType Leaf)) {
            throw "The jq-lsp release archive was not downloaded."
        }

        # Verify SHA-256 before extracting anything.
        $actualHash = (
            Get-FileHash -LiteralPath $archivePath -Algorithm SHA256
        ).Hash.ToLowerInvariant()

        if ($actualHash -ne $script:WinDependJqLspExpectedHash) {
            throw "SHA-256 verification failed. Expected $($script:WinDependJqLspExpectedHash), received $actualHash."
        }

        Write-Status -Level OK -Message "jq-lsp archive SHA-256 verification passed."

        # Extract into an isolated directory.
        New-Item -ItemType Directory -Path $extractDirectory -Force |
            Out-Null

        Expand-Archive `
            -LiteralPath $archivePath `
            -DestinationPath $extractDirectory `
            -Force

        $binary = Get-ChildItem `
            -LiteralPath $extractDirectory `
            -Filter "jq-lsp.exe" `
            -File `
            -Recurse |
            Select-Object -First 1

        if (-not $binary) {
            throw "jq-lsp.exe was not found in the release archive."
        }

        # Stage and validate before changing the installed executable.
        Copy-Item `
            -LiteralPath $binary.FullName `
            -Destination $stagedBinary `
            -Force

        if (-not (Test-Path -LiteralPath $stagedBinary -PathType Leaf)) {
            throw "Staging failed: jq-lsp.exe is missing."
        }

        $stagedVersionOutput = & $stagedBinary --version 2>&1
        $stagedExitCode = $LASTEXITCODE
        $stagedVersion = ($stagedVersionOutput | Out-String).Trim()

        if ($stagedExitCode -ne 0) {
            throw "The downloaded jq-lsp executable failed its version check (exit code $stagedExitCode): $stagedVersion"
        }

        if (
            $stagedVersion -notmatch [regex]::Escape(
                $script:WinDependJqLspVersion
            )
        ) {
            throw "Downloaded executable reported an unexpected version. Expected $($script:WinDependJqLspVersion); received: $stagedVersion"
        }

        Write-Status -Level OK -Message "Staged jq-lsp executable verified: $stagedVersion"

        # Install only after download, checksum, extraction, and validation pass.
        New-Item -ItemType Directory -Path $installDirectory -Force |
            Out-Null

        Move-Item `
            -LiteralPath $stagedBinary `
            -Destination $installedBinary `
            -Force

        if (-not (Test-Path -LiteralPath $installedBinary -PathType Leaf)) {
            throw "Installation failed: jq-lsp.exe is missing from $installDirectory."
        }

        # Update persistent and current-process PATH.
        Add-WinDependJqLspPath -Directory $installDirectory

        # Verify the installed executable.
        $installedVersionOutput = & $installedBinary --version 2>&1
        $installedExitCode = $LASTEXITCODE
        $installedVersion = ($installedVersionOutput | Out-String).Trim()

        if ($installedExitCode -ne 0) {
            throw "Installed jq-lsp failed its version check (exit code $installedExitCode): $installedVersion"
        }

        if (
            $installedVersion -notmatch [regex]::Escape(
                $script:WinDependJqLspVersion
            )
        ) {
            throw "Installed executable reported an unexpected version. Expected $($script:WinDependJqLspVersion); received: $installedVersion"
        }

        # Confirm command resolution through the updated process PATH.
        $resolvedCommand = Get-Application -Name "jq-lsp.exe"

        if (-not $resolvedCommand) {
            throw "jq-lsp is installed, but PowerShell cannot resolve jq-lsp.exe through PATH."
        }

        if (
            [System.IO.Path]::GetFullPath($resolvedCommand) -ine
            [System.IO.Path]::GetFullPath($installedBinary)
        ) {
            throw "PowerShell resolved jq-lsp to an unexpected executable: $resolvedCommand"
        }

        Write-Status -Level OK -Message "jq-lsp installation verified."
        Write-Status -Level INFO -Message "Version: $installedVersion"
        Write-Status -Level INFO -Message "Executable: $installedBinary"

        return [PSCustomObject]@{
            Path    = $installedBinary
            Version = $installedVersion
        }
    }
    finally {
        if (Test-Path -LiteralPath $tempDirectory) {
            Remove-Item `
                -LiteralPath $tempDirectory `
                -Recurse `
                -Force `
                -ErrorAction SilentlyContinue
        }
    }
}

function Initialize-WinDependJqLsp {
    [CmdletBinding()]
    param()

    $state = Get-WinDependState

    if (-not $state.Initialized) {
        throw "Windows dependency core has not been initialized."
    }

    if (-not $IsWindows) {
        throw "jq-lsp provisioning is supported only on Windows."
    }

    foreach ($property in @(
        "JqLspPath"
        "JqLspVersion"
    )) {
        if ($state.PSObject.Properties.Name -notcontains $property) {
            $state | Add-Member -NotePropertyName $property -NotePropertyValue $null
        }
    }

    Invoke-Step -Name "Install and verify jq-lsp" -Action {
        $result = Install-WinDependJqLsp

        $state.JqLspPath = $result.Path
        $state.JqLspVersion = $result.Version
    } | Out-Null

    return $state
}

