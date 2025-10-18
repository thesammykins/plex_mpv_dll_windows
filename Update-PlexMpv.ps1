<#
.SYNOPSIS
    Updates Plex's libmpv-2.dll with the latest version from mpv-winbuild.

.DESCRIPTION
    This script automatically downloads the latest libmpv-2.dll from the
    zhongfly/mpv-winbuild GitHub releases and replaces Plex's bundled version.
    It creates backups before replacement and logs all operations.

.PARAMETER PlexPath
    Path to Plex installation directory. Defaults to 'C:\Program Files\Plex\Plex'

.PARAMETER BackupPath
    Path where backups will be stored. Defaults to script directory\backups

.PARAMETER Force
    Force update even if the version is already current

.PARAMETER ConfigPath
    Path to custom config.json file

.EXAMPLE
    .\Update-PlexMpv.ps1
    Updates using default settings

.EXAMPLE
    .\Update-PlexMpv.ps1 -PlexPath "D:\Plex\Plex" -Force
    Updates with custom Plex path and forces update

.NOTES
    Requires Administrator privileges to modify files in Program Files
#>

[CmdletBinding()]
param(
    [Parameter()]
    [string]$PlexPath,

    [Parameter()]
    [string]$BackupPath,

    [Parameter()]
    [switch]$Force,

    [Parameter()]
    [string]$ConfigPath = (Join-Path $PSScriptRoot "config.json")
)

# Requires elevation
#Requires -RunAsAdministrator

# Script configuration
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

# Initialize script variables
$ScriptName = "Update-PlexMpv"
$ScriptVersion = "1.0.0"
$GitHubRepo = "zhongfly/mpv-winbuild"
$TempDir = Join-Path $env:TEMP "plex_mpv_update"
$LogDir = Join-Path $PSScriptRoot "logs"
$LogFile = Join-Path $LogDir "$ScriptName-$(Get-Date -Format 'yyyy-MM-dd').log"

# Load configuration
function Load-Configuration {
    $defaultConfig = @{
        PlexPath = "C:\Program Files\Plex\Plex"
        BackupPath = Join-Path $PSScriptRoot "backups"
        DllFileName = "libmpv-2.dll"
        KeepBackups = 5
        CheckForUpdates = $true
    }

    if (Test-Path $ConfigPath) {
        try {
            $customConfig = Get-Content $ConfigPath -Raw | ConvertFrom-Json
            foreach ($key in $customConfig.PSObject.Properties.Name) {
                $defaultConfig[$key] = $customConfig.$key
            }
            Write-Log "Configuration loaded from: $ConfigPath"
        }
        catch {
            Write-Log "Warning: Could not load config file. Using defaults." -Level Warning
        }
    }

    return [PSCustomObject]$defaultConfig
}

# Logging function
function Write-Log {
    param(
        [Parameter(Mandatory)]
        [string]$Message,

        [Parameter()]
        [ValidateSet('Info', 'Warning', 'Error', 'Success')]
        [string]$Level = 'Info'
    )

    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $logMessage = "[$timestamp] [$Level] $Message"

    # Ensure log directory exists
    if (-not (Test-Path $LogDir)) {
        New-Item -ItemType Directory -Path $LogDir -Force | Out-Null
    }

    # Write to log file
    Add-Content -Path $LogFile -Value $logMessage

    # Write to console with colors
    switch ($Level) {
        'Info'    { Write-Host $logMessage -ForegroundColor Cyan }
        'Warning' { Write-Host $logMessage -ForegroundColor Yellow }
        'Error'   { Write-Host $logMessage -ForegroundColor Red }
        'Success' { Write-Host $logMessage -ForegroundColor Green }
    }
}

# Get latest release from GitHub
function Get-LatestRelease {
    param([string]$Repo)

    Write-Log "Fetching latest release from $Repo..."

    try {
        $apiUrl = "https://api.github.com/repos/$Repo/releases/latest"
        $headers = @{
            'User-Agent' = 'Plex-MPV-Updater'
            'Accept' = 'application/vnd.github.v3+json'
        }

        $release = Invoke-RestMethod -Uri $apiUrl -Headers $headers -Method Get

        Write-Log "Latest release: $($release.tag_name) published on $($release.published_at)"
        return $release
    }
    catch {
        Write-Log "Failed to fetch release information: $_" -Level Error
        throw
    }
}

# Download file with progress
function Download-File {
    param(
        [string]$Url,
        [string]$OutputPath
    )

    Write-Log "Downloading from: $Url"
    Write-Log "Saving to: $OutputPath"

    try {
        $webClient = New-Object System.Net.WebClient
        $webClient.DownloadFile($Url, $OutputPath)
        $webClient.Dispose()

        if (Test-Path $OutputPath) {
            $size = (Get-Item $OutputPath).Length / 1MB
            Write-Log "Download complete. Size: $([math]::Round($size, 2)) MB" -Level Success
            return $true
        }
        return $false
    }
    catch {
        Write-Log "Download failed: $_" -Level Error
        throw
    }
}

# Extract DLL from 7z archive
function Extract-DllFrom7z {
    param(
        [string]$ArchivePath,
        [string]$OutputPath
    )

    Write-Log "Extracting libmpv-2.dll from archive..."

    # Check for 7-Zip installation
    $7zipPaths = @(
        "C:\Program Files\7-Zip\7z.exe",
        "C:\Program Files (x86)\7-Zip\7z.exe"
    )

    $7zipExe = $7zipPaths | Where-Object { Test-Path $_ } | Select-Object -First 1

    if ($7zipExe) {
        Write-Log "Using 7-Zip: $7zipExe"

        # Extract to temp directory first
        $extractTemp = Join-Path $TempDir "extracted"
        New-Item -ItemType Directory -Path $extractTemp -Force | Out-Null

        $arguments = "x `"$ArchivePath`" -o`"$extractTemp`" libmpv-2.dll -y"
        $process = Start-Process -FilePath $7zipExe -ArgumentList $arguments -Wait -PassThru -NoNewWindow

        if ($process.ExitCode -eq 0) {
            # Find the DLL in the extracted contents
            $dllFile = Get-ChildItem -Path $extractTemp -Filter "libmpv-2.dll" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1

            if ($dllFile) {
                Copy-Item -Path $dllFile.FullName -Destination $OutputPath -Force
                Write-Log "Successfully extracted libmpv-2.dll" -Level Success
                return $true
            }
        }
    }
    else {
        Write-Log "7-Zip not found. Attempting PowerShell extraction..." -Level Warning

        # Try using Expand-Archive (requires .zip, not .7z)
        # For .7z files without 7-Zip, we'll need to inform the user
        Write-Log "7-Zip is required to extract .7z files. Please install 7-Zip from https://www.7-zip.org/" -Level Error
        return $false
    }

    Write-Log "Failed to extract DLL from archive" -Level Error
    return $false
}

# Create backup of current DLL
function Backup-CurrentDll {
    param(
        [string]$SourcePath,
        [string]$BackupDir,
        [int]$KeepBackups
    )

    if (-not (Test-Path $SourcePath)) {
        Write-Log "Source DLL not found: $SourcePath" -Level Warning
        return $null
    }

    # Ensure backup directory exists
    if (-not (Test-Path $BackupDir)) {
        New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
        Write-Log "Created backup directory: $BackupDir"
    }

    # Create timestamped backup
    $timestamp = Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'
    $backupFileName = "libmpv-2_backup_$timestamp.dll"
    $backupPath = Join-Path $BackupDir $backupFileName

    try {
        Copy-Item -Path $SourcePath -Destination $backupPath -Force
        Write-Log "Backup created: $backupPath" -Level Success

        # Clean up old backups
        $backups = Get-ChildItem -Path $BackupDir -Filter "libmpv-2_backup_*.dll" |
                   Sort-Object LastWriteTime -Descending

        if ($backups.Count -gt $KeepBackups) {
            $backups | Select-Object -Skip $KeepBackups | ForEach-Object {
                Remove-Item $_.FullName -Force
                Write-Log "Removed old backup: $($_.Name)"
            }
        }

        return $backupPath
    }
    catch {
        Write-Log "Failed to create backup: $_" -Level Error
        throw
    }
}

# Get file version
function Get-DllVersion {
    param([string]$FilePath)

    if (Test-Path $FilePath) {
        try {
            $versionInfo = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($FilePath)
            return $versionInfo.FileVersion
        }
        catch {
            return "Unknown"
        }
    }
    return $null
}

# Main update logic
function Update-PlexMpvDll {
    Write-Log "========================================"
    Write-Log "$ScriptName v$ScriptVersion - Starting update process"
    Write-Log "========================================"

    # Load configuration
    $config = Load-Configuration

    # Override with parameters if provided
    if ($PlexPath) { $config.PlexPath = $PlexPath }
    if ($BackupPath) { $config.BackupPath = $BackupPath }

    $plexDllPath = Join-Path $config.PlexPath $config.DllFileName

    # Validate Plex installation
    if (-not (Test-Path $config.PlexPath)) {
        Write-Log "Plex installation not found at: $($config.PlexPath)" -Level Error
        Write-Log "Please specify the correct path using -PlexPath parameter or update config.json" -Level Error
        return $false
    }

    Write-Log "Plex installation found: $($config.PlexPath)"

    # Get current DLL version
    $currentVersion = Get-DllVersion -FilePath $plexDllPath
    Write-Log "Current libmpv version: $currentVersion"

    # Create temp directory
    if (Test-Path $TempDir) {
        Remove-Item $TempDir -Recurse -Force
    }
    New-Item -ItemType Directory -Path $TempDir -Force | Out-Null

    try {
        # Get latest release
        $release = Get-LatestRelease -Repo $GitHubRepo

        # Find the mpv-dev x86_64 asset
        $asset = $release.assets | Where-Object {
            $_.name -match 'mpv-dev-x86_64.*\.7z$'
        } | Select-Object -First 1

        if (-not $asset) {
            Write-Log "Could not find mpv-dev x86_64 asset in latest release" -Level Error
            return $false
        }

        Write-Log "Found asset: $($asset.name)"

        # Check if update is needed
        if (-not $Force -and $currentVersion) {
            Write-Log "Checking if update is needed..."
            # Simple check: if the release tag is newer than a marker file
            $versionFile = Join-Path $PSScriptRoot ".last_update_version"
            if (Test-Path $versionFile) {
                $lastVersion = Get-Content $versionFile -Raw
                if ($lastVersion.Trim() -eq $release.tag_name) {
                    Write-Log "Already running the latest version: $($release.tag_name)" -Level Success
                    Write-Log "Use -Force to update anyway"
                    return $true
                }
            }
        }

        # Download archive
        $archivePath = Join-Path $TempDir $asset.name
        if (-not (Download-File -Url $asset.browser_download_url -OutputPath $archivePath)) {
            return $false
        }

        # Extract DLL
        $extractedDllPath = Join-Path $TempDir "libmpv-2.dll"
        if (-not (Extract-DllFrom7z -ArchivePath $archivePath -OutputPath $extractedDllPath)) {
            return $false
        }

        # Get new DLL version
        $newVersion = Get-DllVersion -FilePath $extractedDllPath
        Write-Log "New libmpv version: $newVersion"

        # Create backup
        $backupPath = Backup-CurrentDll -SourcePath $plexDllPath -BackupDir $config.BackupPath -KeepBackups $config.KeepBackups

        # Replace DLL
        Write-Log "Replacing Plex DLL..."
        try {
            Copy-Item -Path $extractedDllPath -Destination $plexDllPath -Force
            Write-Log "Successfully updated libmpv-2.dll!" -Level Success

            # Save version marker
            $versionFile = Join-Path $PSScriptRoot ".last_update_version"
            $release.tag_name | Out-File $versionFile -Force

            Write-Log "Update complete! Restart Plex for changes to take effect." -Level Success
            return $true
        }
        catch {
            Write-Log "Failed to replace DLL: $_" -Level Error

            # Attempt to restore from backup
            if ($backupPath -and (Test-Path $backupPath)) {
                Write-Log "Attempting to restore from backup..."
                try {
                    Copy-Item -Path $backupPath -Destination $plexDllPath -Force
                    Write-Log "Restored from backup successfully" -Level Success
                }
                catch {
                    Write-Log "Failed to restore from backup: $_" -Level Error
                }
            }
            return $false
        }
    }
    catch {
        Write-Log "Update failed: $_" -Level Error
        return $false
    }
    finally {
        # Cleanup temp directory
        if (Test-Path $TempDir) {
            try {
                Remove-Item $TempDir -Recurse -Force -ErrorAction SilentlyContinue
                Write-Log "Cleaned up temporary files"
            }
            catch {
                Write-Log "Warning: Could not clean up temp directory: $TempDir" -Level Warning
            }
        }
    }
}

# Run the update
try {
    $result = Update-PlexMpvDll
    exit ($result ? 0 : 1)
}
catch {
    Write-Log "Unhandled error: $_" -Level Error
    exit 1
}
