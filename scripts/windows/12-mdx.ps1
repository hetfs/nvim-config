
# Provision and verify the MDX development toolchain.
#
# This file is intended to be dot-sourced by bootstrap.ps1.
# Dot-sourcing defines functions only. It does not install anything.
#
# Explicit entry point:
#   Initialize-WinDependMdx
#
# Optional workspace:
#   Initialize-WinDependMdx -WorkspacePath "C:\Projects\my-mdx-project"
#
# Global tools managed by mise:
#   - Node.js 26
#   - dprint
#   - @mdx-js/language-server 0.6.4
#
# Optional workspace dependency:
#   - TypeScript 6.0.3
#
# Additional checks:
#   - dprint plugins are validated through dprint.json.
#   - Tree-sitter CLI and native compiler are verified, not installed.
#
# Installation policy:
#   - mise is installed automatically if missing.
#   - Global tools are managed through mise.
#   - Workspace TypeScript is installed as an exact npm development dependency.
#   - mise and shim directories are added to the current process and user PATH.
#   - Does not install Tree-sitter CLI or a native compiler.

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

$script:WinDependMdxGlobalTools = @(
    "node@26"
    "dprint"
    "npm:@mdx-js/language-server@0.6.4"
)

$script:WinDependMdxRequiredTypescriptVersion = "6.0.3"

$script:WinDependMdxRequiredDprintPlugins = @(
    "npm:dprint-plugin-mdx"
    "npm:@dprint/typescript@0.100.0"
)

$script:WinDependMdxMiseCommand = $null
$script:WinDependMdxShimsDirectory = $null

# ---------------------------------------------------------------------------
# PATH management
# ---------------------------------------------------------------------------

function Add-WinDependMdxPathEntry {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$Directory,

        [Parameter(Mandatory)]
        [ValidateSet("Process", "User")]
        [string]$Scope
    )

    if (-not (Test-Path -LiteralPath $Directory -PathType Container)) {
        throw "PATH directory does not exist: $Directory"
    }

    $normalizedDirectory = [System.IO.Path]::GetFullPath($Directory).
        TrimEnd('\', '/')

    if ($Scope -eq "Process") {
        $entries = @(
            $env:Path -split [regex]::Escape([System.IO.Path]::PathSeparator) |
                Where-Object {
                    -not [string]::IsNullOrWhiteSpace($_)
                }
        )

        foreach ($entry in $entries) {
            try {
                $candidate = [System.IO.Path]::GetFullPath(
                    [Environment]::ExpandEnvironmentVariables(
                        $entry.Trim().Trim('"')
                    )
                ).TrimEnd('\', '/')
            }
            catch {
                continue
            }

            if ($candidate -ieq $normalizedDirectory) {
                return
            }
        }

        $env:Path = (@($Directory) + $entries) -join [System.IO.Path]::PathSeparator

        return
    }

    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")

    $userEntries = @(
        $userPath -split [regex]::Escape([System.IO.Path]::PathSeparator) |
            Where-Object {
                -not [string]::IsNullOrWhiteSpace($_)
            }
    )

    foreach ($entry in $userEntries) {
        try {
            $candidate = [System.IO.Path]::GetFullPath(
                [Environment]::ExpandEnvironmentVariables(
                    $entry.Trim().Trim('"')
                )
            ).TrimEnd('\', '/')
        }
        catch {
            continue
        }

        if ($candidate -ieq $normalizedDirectory) {
            return
        }
    }

    $newUserPath = (@($userEntries) + $Directory) -join [System.IO.Path]::PathSeparator

    [Environment]::SetEnvironmentVariable(
        "Path",
        $newUserPath,
        "User"
    )
}

# ---------------------------------------------------------------------------
# External command execution
# ---------------------------------------------------------------------------

function Invoke-WinDependMdxCommand {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$Command,

        [string[]]$Arguments = @()
    )

    $output = @(& $Command @Arguments 2>&1)
    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0) {
        $argumentText = $Arguments -join " "
        $outputText = $output -join "`n"

        throw "Command failed with exit code ${exitCode}: $Command $argumentText`n$outputText"
    }

    return $output
}

# ---------------------------------------------------------------------------
# mise discovery and initialization
# ---------------------------------------------------------------------------

function Get-WinDependMdxMiseCommand {
    [CmdletBinding()]
    param()

    $mise = Get-Application -Name "mise.exe"

    if ($mise) {
        return $mise
    }

    $mise = Get-Application -Name "mise"

    if ($mise) {
        return $mise
    }

    $miseBin = Join-Path $HOME ".local\bin"
    $miseExe = Join-Path $miseBin "mise.exe"

    if (Test-Path -LiteralPath $miseExe -PathType Leaf) {
        return $miseExe
    }

    return $null
}

function Initialize-WinDependMdxMise {
    [CmdletBinding()]
    param()

    Write-Status -Level INFO -Message "Checking mise installation."

    $miseBin = Join-Path $HOME ".local\bin"
    $miseExe = Join-Path $miseBin "mise.exe"

    $miseCommand = Get-WinDependMdxMiseCommand

    if (-not $miseCommand) {
        Write-Status -Level INFO -Message "mise is missing. Installing mise."

        try {
            $installerScript = Invoke-RestMethod `
                -Uri "https://mise.run/powershell" `
                -ErrorAction Stop

            if ([string]::IsNullOrWhiteSpace($installerScript)) {
                throw "The mise installer returned an empty response."
            }

            Invoke-Expression $installerScript
        }
        catch {
            throw @"
Failed to install mise automatically.

Installer error:
$($_.Exception.Message)

Manual installation:
irm https://mise.run/powershell | iex
"@
        }

        if (Test-Path -LiteralPath $miseBin -PathType Container) {
            Add-WinDependMdxPathEntry -Directory $miseBin -Scope Process
            Add-WinDependMdxPathEntry -Directory $miseBin -Scope User
        }

        $miseCommand = Get-WinDependMdxMiseCommand
    }

    if (-not $miseCommand) {
        throw "mise was not found after installation. Expected: $miseExe"
    }

    $script:WinDependMdxMiseCommand = $miseCommand

    # Determine the mise shims directory.
    if (-not [string]::IsNullOrWhiteSpace($env:MISE_SHIMS_DIR)) {
        $script:WinDependMdxShimsDirectory = [Environment]::ExpandEnvironmentVariables(
            $env:MISE_SHIMS_DIR
        )
    }
    elseif (-not [string]::IsNullOrWhiteSpace($env:MISE_DATA_DIR)) {
        $script:WinDependMdxShimsDirectory = Join-Path `
            $env:MISE_DATA_DIR `
            "shims"
    }
    else {
        $script:WinDependMdxShimsDirectory = Join-Path `
            $env:LOCALAPPDATA `
            "mise\shims"
    }

    Write-Status -Level OK -Message "mise executable: $script:WinDependMdxMiseCommand"

    $versionOutput = Invoke-WinDependMdxCommand `
        -Command $script:WinDependMdxMiseCommand `
        -Arguments @("--version")

    Write-Status -Level OK -Message "mise $($versionOutput -join ' ') verified."
}

function Invoke-WinDependMdxMise {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string[]]$Arguments
    )

    if ([string]::IsNullOrWhiteSpace($script:WinDependMdxMiseCommand)) {
        throw "mise has not been initialized."
    }

    return Invoke-WinDependMdxCommand `
        -Command $script:WinDependMdxMiseCommand `
        -Arguments $Arguments
}

# ---------------------------------------------------------------------------
# mise shims
# ---------------------------------------------------------------------------

function Initialize-WinDependMdxShims {
    [CmdletBinding()]
    param()

    Write-Status -Level INFO -Message "Refreshing mise shims."

    Invoke-WinDependMdxMise -Arguments @("reshim") | Out-Null

    $shimsDirectory = $script:WinDependMdxShimsDirectory

    if (
        [string]::IsNullOrWhiteSpace($shimsDirectory) -or
        -not (Test-Path -LiteralPath $shimsDirectory -PathType Container)
    ) {
        throw @"
mise reshim completed, but its shims directory does not exist:
$shimsDirectory

Check the mise shims_dir setting or MISE_SHIMS_DIR environment variable.
"@
    }

    Add-WinDependMdxPathEntry -Directory $shimsDirectory -Scope Process
    Add-WinDependMdxPathEntry -Directory $shimsDirectory -Scope User

    Write-Status -Level OK -Message "mise shims directory: $shimsDirectory"
    Write-Status -Level OK -Message "mise shims added to current process and user PATH."
}

# ---------------------------------------------------------------------------
# Global MDX tools
# ---------------------------------------------------------------------------

function Install-WinDependMdxGlobalTools {
    [CmdletBinding()]
    param()

    Write-Status -Level INFO -Message "Installing global MDX tools through mise."

    foreach ($tool in $script:WinDependMdxGlobalTools) {
        Write-Status -Level INFO -Message "Installing or verifying $tool."

        Invoke-WinDependMdxMise -Arguments @(
            "use"
            "--global"
            $tool
        ) | Out-Null
    }

    Write-Status -Level OK -Message "Global MDX tools are configured through mise."
}

# ---------------------------------------------------------------------------
# Application discovery
# ---------------------------------------------------------------------------

function Get-WinDependMdxApplication {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string[]]$Names
    )

    foreach ($name in $Names) {
        # Get-Application returns a string containing the executable path.
        # It does not return a Get-Command object.

        $application = Get-Application -Name $name

        if ($application) {
            return $application
        }
    }

    return $null
}

# ---------------------------------------------------------------------------
# MDX language server verification
# ---------------------------------------------------------------------------

function Test-WinDependMdxLanguageServer {
    [CmdletBinding()]
    param()

    Write-Status -Level INFO -Message "Verifying MDX language server."

    $languageServer = Get-WinDependMdxApplication -Names @(
        "mdx-language-server.exe"
        "mdx-language-server.cmd"
        "mdx-language-server"
    )

    if (-not $languageServer) {
        # Rebuild shims once in case npm created its executable link late.
        Invoke-WinDependMdxMise -Arguments @("reshim") | Out-Null

        $languageServer = Get-WinDependMdxApplication -Names @(
            "mdx-language-server.exe"
            "mdx-language-server.cmd"
            "mdx-language-server"
        )
    }

    if (-not $languageServer) {
        throw @"
The @mdx-js/language-server package was configured through mise, but its
executable is not discoverable through PATH.

Expected shim directory:
$script:WinDependMdxShimsDirectory

Check the installation with:
mise ls --installed
mise which mdx-language-server
"@
    }

    # $languageServer is already the executable path string.
    Write-Status -Level OK -Message "MDX language server: $languageServer"

    return $languageServer
}

# ---------------------------------------------------------------------------
# Workspace validation
# ---------------------------------------------------------------------------

function Resolve-WinDependMdxWorkspace {
    [CmdletBinding()]
    param(
        [string]$WorkspacePath
    )

    if ([string]::IsNullOrWhiteSpace($WorkspacePath)) {
        Write-Status -Level INFO -Message "No workspace supplied. Global MDX tools only."
        return $null
    }

    if (-not (Test-Path -LiteralPath $WorkspacePath -PathType Container)) {
        throw "Workspace directory does not exist: $WorkspacePath"
    }

    $resolvedWorkspace = (Resolve-Path -LiteralPath $WorkspacePath).Path

    $packageJson = Join-Path $resolvedWorkspace "package.json"
    $dprintConfig = Join-Path $resolvedWorkspace "dprint.json"

    if (-not (Test-Path -LiteralPath $packageJson -PathType Leaf)) {
        throw "Workspace package.json not found: $packageJson"
    }

    if (-not (Test-Path -LiteralPath $dprintConfig -PathType Leaf)) {
        throw "Workspace dprint.json not found: $dprintConfig"
    }

    Write-Status -Level OK -Message "Workspace: $resolvedWorkspace"

    return $resolvedWorkspace
}

# ---------------------------------------------------------------------------
# Workspace TypeScript
# ---------------------------------------------------------------------------

function Install-WinDependMdxWorkspaceTypescript {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$WorkspacePath
    )

    $typescriptPackage = Join-Path `
        $WorkspacePath `
        "node_modules\typescript\package.json"

    $installedVersion = $null

    if (Test-Path -LiteralPath $typescriptPackage -PathType Leaf) {
        try {
            $packageData = Get-Content `
                -LiteralPath $typescriptPackage `
                -Raw |
                ConvertFrom-Json -ErrorAction Stop

            $installedVersion = [string]$packageData.version
        }
        catch {
            Write-Status -Level WARN -Message "Unable to read the installed TypeScript package metadata."
        }
    }

    if ($installedVersion -eq $script:WinDependMdxRequiredTypescriptVersion) {
        Write-Status -Level OK -Message "TypeScript $installedVersion is already installed."
        return $installedVersion
    }

    if ($installedVersion) {
        Write-Status -Level WARN -Message "Found TypeScript $installedVersion. Expected $script:WinDependMdxRequiredTypescriptVersion."
    }

    Write-Status -Level INFO -Message "Installing TypeScript $script:WinDependMdxRequiredTypescriptVersion in the workspace."

    Push-Location $WorkspacePath

    try {
        Invoke-WinDependMdxMise -Arguments @(
            "exec"
            "--"
            "npm"
            "install"
            "--save-dev"
            "--save-exact"
            "typescript@$($script:WinDependMdxRequiredTypescriptVersion)"
        ) | Out-Null
    }
    finally {
        Pop-Location
    }

    if (-not (Test-Path -LiteralPath $typescriptPackage -PathType Leaf)) {
        throw "TypeScript installation completed, but package metadata was not found: $typescriptPackage"
    }

    $packageData = Get-Content `
        -LiteralPath $typescriptPackage `
        -Raw |
        ConvertFrom-Json -ErrorAction Stop

    if ($packageData.version -ne $script:WinDependMdxRequiredTypescriptVersion) {
        throw "TypeScript version verification failed. Expected $script:WinDependMdxRequiredTypescriptVersion; found $($packageData.version)."
    }

    Write-Status -Level OK -Message "TypeScript $($packageData.version) installed and verified."

    return [string]$packageData.version
}

# ---------------------------------------------------------------------------
# dprint configuration
# ---------------------------------------------------------------------------

function Test-WinDependMdxDprintConfiguration {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$WorkspacePath
    )

    $dprintConfig = Join-Path $WorkspacePath "dprint.json"

    Write-Status -Level INFO -Message "Validating dprint plugin configuration."

    try {
        $config = Get-Content `
            -LiteralPath $dprintConfig `
            -Raw |
            ConvertFrom-Json -ErrorAction Stop
    }
    catch {
        throw "Unable to parse dprint configuration '$dprintConfig': $($_.Exception.Message)"
    }

    if (-not $config.plugins) {
        throw "No plugins array found in $dprintConfig"
    }

    foreach ($plugin in $script:WinDependMdxRequiredDprintPlugins) {
        if ($config.plugins -notcontains $plugin) {
            throw "Missing dprint plugin in dprint.json: $plugin"
        }

        Write-Status -Level OK -Message "dprint plugin configured: $plugin"
    }
}

# ---------------------------------------------------------------------------
# Tree-sitter and native compiler verification
# ---------------------------------------------------------------------------

function Test-WinDependMdxBuildTools {
    [CmdletBinding()]
    param()

    Write-Status -Level INFO -Message "Checking Tree-sitter build tools."

    $treeSitter = Get-WinDependMdxApplication -Names @(
        "tree-sitter.exe"
        "tree-sitter"
    )

    if ($treeSitter) {
        $versionOutput = Invoke-WinDependMdxCommand `
            -Command $treeSitter `
            -Arguments @("--version")

        Write-Status -Level OK -Message "Tree-sitter CLI: $($versionOutput -join ' ')"
    }
    else {
        Write-Status -Level WARN -Message "Tree-sitter CLI is not available on PATH. It is not installed by this module."
    }

    $compiler = Get-WinDependMdxApplication -Names @(
        "gcc.exe"
        "clang.exe"
    )

    if ($compiler) {
        Write-Status -Level OK -Message "Native compiler available: $compiler"
    }
    else {
        Write-Status -Level WARN -Message "GCC or Clang was not found. Native parser compilation may fail."
    }
}

# ---------------------------------------------------------------------------
# MDX dependency initialization
# ---------------------------------------------------------------------------

function Initialize-WinDependMdx {
    [CmdletBinding()]
    param(
        [ValidateNotNullOrEmpty()]
        [string]$WorkspacePath
    )

    $state = Get-WinDependState

    if (-not $state.Initialized) {
        throw "Core infrastructure has not been initialized. Run Initialize-WinDependCore first."
    }

    if (-not $IsWindows) {
        throw "MDX dependency provisioning currently supports Windows only."
    }

    # Initialize shared state properties before accessing them.
    $stateProperties = @{
        MisePath              = $null
        MiseShimsDirectory    = $null
        MdxLanguageServerPath = $null
        MdxTypeScriptVersion  = $null
    }

    foreach ($propertyName in $stateProperties.Keys) {
        if (-not ($state.PSObject.Properties.Name -contains $propertyName)) {
            $state | Add-Member `
                -MemberType NoteProperty `
                -Name $propertyName `
                -Value $stateProperties[$propertyName]
        }
    }

    Invoke-Step -Name "Install and verify MDX development toolchain" -Action {

        # Initialize mise and install global tools.
        Initialize-WinDependMdxMise

        $state.MisePath = $script:WinDependMdxMiseCommand

        Install-WinDependMdxGlobalTools

        Initialize-WinDependMdxShims

        $state.MiseShimsDirectory = $script:WinDependMdxShimsDirectory

        # Verify the language-server executable.
        $state.MdxLanguageServerPath = Test-WinDependMdxLanguageServer

        # Resolve and configure the optional workspace.
        $resolvedWorkspace = Resolve-WinDependMdxWorkspace `
            -WorkspacePath $WorkspacePath

        if ($resolvedWorkspace) {
            $state.MdxTypeScriptVersion = Install-WinDependMdxWorkspaceTypescript `
                -WorkspacePath $resolvedWorkspace

            Test-WinDependMdxDprintConfiguration `
                -WorkspacePath $resolvedWorkspace
        }

        # These tools are checked but are not installed by this module.
        Test-WinDependMdxBuildTools

        # Verify the global toolchain through mise.
        Write-Status -Level INFO -Message "Verifying global MDX toolchain."

        foreach ($tool in @("node", "npm", "dprint")) {
            $versionOutput = Invoke-WinDependMdxMise -Arguments @(
                "exec"
                "--"
                $tool
                "--version"
            )

            Write-Status -Level OK -Message "$tool`: $($versionOutput -join ' ')"
        }

        Write-Status -Level OK -Message "MDX development toolchain is ready."
    } | Out-Null

    return $state
}

