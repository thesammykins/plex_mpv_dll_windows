# Plex MPV Auto-Updater

Automatically update Plex for Windows with the latest `libmpv-2.dll` from the [mpv-winbuild](https://github.com/zhongfly/mpv-winbuild) project. This ensures your Plex installation has the latest MPV player with all performance improvements and bug fixes.

## Features

- ✅ **Automatic Updates**: Downloads the latest libmpv-2.dll from mpv-winbuild releases
- ✅ **Safe Backups**: Creates timestamped backups before replacing DLL (keeps last 5 by default)
- ✅ **Version Tracking**: Skips download if already up-to-date
- ✅ **Scheduled Automation**: Windows Task Scheduler integration for hands-free updates
- ✅ **Detailed Logging**: Comprehensive logs for troubleshooting
- ✅ **Rollback Support**: Easy restoration from backups if needed
- ✅ **Configurable**: Customize paths and behavior via config file

## Requirements

- **Windows 10/11** with PowerShell 5.1 or later (built-in)
- **Administrator privileges** (required to modify Program Files)
- **7-Zip** installed ([Download](https://www.7-zip.org/))
- **Internet connection** to download updates from GitHub

## Quick Start

### 1. Install 7-Zip

Download and install 7-Zip from [7-zip.org](https://www.7-zip.org/). The script needs this to extract the `.7z` archive.

### 2. Download This Script

Clone or download this repository to a permanent location on your computer:

```powershell
cd C:\Tools
git clone <repository-url> plex-mpv-updater
cd plex-mpv-updater
```

Or download and extract the ZIP file to a location like `C:\Tools\plex-mpv-updater`.

### 3. Run Initial Update

Open PowerShell as Administrator and run:

```powershell
cd C:\Tools\plex-mpv-updater
.\Update-PlexMpv.ps1
```

This will:
- Download the latest libmpv-2.dll
- Back up your current version
- Replace Plex's DLL with the new one
- Create logs in the `logs` folder

### 4. Set Up Automatic Updates

To enable automatic weekly updates:

```powershell
.\Install-ScheduledTask.ps1
```

This creates a Windows Scheduled Task that runs every Sunday at 3:00 AM.

### 5. Restart Plex

After the update, restart Plex for Windows to use the new DLL.

## Configuration

Edit `config.json` to customize the updater:

```json
{
  "PlexPath": "C:\\Program Files\\Plex\\Plex",
  "BackupPath": null,
  "DllFileName": "libmpv-2.dll",
  "KeepBackups": 5,
  "CheckForUpdates": true
}
```

### Configuration Options

| Option | Description | Default |
|--------|-------------|---------|
| `PlexPath` | Plex installation directory | `C:\Program Files\Plex\Plex` |
| `BackupPath` | Where backups are stored | `backups` folder in script directory |
| `DllFileName` | DLL filename to update | `libmpv-2.dll` |
| `KeepBackups` | Number of backups to retain | `5` |
| `CheckForUpdates` | Check version before downloading | `true` |

## Usage

### Manual Update

Run the update script manually:

```powershell
.\Update-PlexMpv.ps1
```

### Force Update

Force an update even if you're already running the latest version:

```powershell
.\Update-PlexMpv.ps1 -Force
```

### Custom Plex Path

If Plex is installed in a non-standard location:

```powershell
.\Update-PlexMpv.ps1 -PlexPath "D:\Plex\Plex"
```

### Check Scheduled Task Status

```powershell
Get-ScheduledTask -TaskName "Update Plex MPV Library"
```

### Run Scheduled Task Manually

```powershell
Start-ScheduledTask -TaskName "Update Plex MPV Library" -TaskPath "\PlexMaintenance\"
```

## Scheduled Task Options

### Install with Custom Schedule

**Daily at 2:00 AM:**
```powershell
.\Install-ScheduledTask.ps1 -Schedule Daily -Time "02:00"
```

**Weekly on Friday at 11:00 PM:**
```powershell
.\Install-ScheduledTask.ps1 -Schedule Weekly -DayOfWeek Friday -Time "23:00"
```

**At System Startup:**
```powershell
.\Install-ScheduledTask.ps1 -Schedule AtStartup
```

### Uninstall Scheduled Task

```powershell
.\Install-ScheduledTask.ps1 -Uninstall
```

## Restoring from Backup

If you need to rollback to a previous version:

1. Navigate to the `backups` folder
2. Find the backup you want to restore (sorted by date)
3. Copy it to `C:\Program Files\Plex\Plex\libmpv-2.dll`

Or use PowerShell:

```powershell
# List available backups
Get-ChildItem -Path .\backups\ | Sort-Object LastWriteTime -Descending

# Restore specific backup (replace timestamp with your backup's timestamp)
Copy-Item -Path ".\backups\libmpv-2_backup_2025-10-19_12-00-00.dll" `
          -Destination "C:\Program Files\Plex\Plex\libmpv-2.dll" -Force
```

## Logs

Logs are stored in the `logs` folder with daily rotation:
- Filename format: `Update-PlexMpv-YYYY-MM-DD.log`
- Check logs for troubleshooting or verification

View the latest log:

```powershell
Get-Content .\logs\Update-PlexMpv-$(Get-Date -Format 'yyyy-MM-dd').log
```

## Troubleshooting

### Error: "7-Zip not found"

**Solution**: Install 7-Zip from [7-zip.org](https://www.7-zip.org/)

### Error: "Access Denied"

**Solution**: Run PowerShell as Administrator

### Error: "Plex installation not found"

**Solution**: Update the `PlexPath` in `config.json` or use the `-PlexPath` parameter

### Plex Won't Start After Update

**Solution**: Restore from backup:

```powershell
# Find latest backup
$backup = Get-ChildItem -Path .\backups\ | Sort-Object LastWriteTime -Descending | Select-Object -First 1

# Restore it
Copy-Item -Path $backup.FullName -Destination "C:\Program Files\Plex\Plex\libmpv-2.dll" -Force
```

### Check If Update Was Successful

```powershell
# Check DLL version
[System.Diagnostics.FileVersionInfo]::GetVersionInfo("C:\Program Files\Plex\Plex\libmpv-2.dll").FileVersion

# Check last update version
Get-Content .\.last_update_version
```

### Scheduled Task Not Running

1. Open Task Scheduler (`taskschd.msc`)
2. Navigate to `Task Scheduler Library > PlexMaintenance`
3. Right-click "Update Plex MPV Library" → "Run"
4. Check the "Last Run Result" (0 = success)
5. Check logs for details

## What Gets Updated?

This script updates only the `libmpv-2.dll` file in your Plex installation. This is the MPV player library that Plex uses for video playback. Updating it provides:

- Latest codec support
- Performance improvements
- Bug fixes from the MPV project
- Better hardware acceleration
- Enhanced subtitle rendering

**Note**: This does NOT update Plex itself, only the MPV player component.

## How It Works

1. **Check for Updates**: Queries the GitHub API for the latest mpv-winbuild release
2. **Download**: Downloads the `mpv-dev-x86_64-*.7z` archive (typically 20-30 MB)
3. **Extract**: Uses 7-Zip to extract `libmpv-2.dll` from the archive
4. **Backup**: Creates a timestamped backup of your current DLL
5. **Replace**: Copies the new DLL to Plex's installation directory
6. **Cleanup**: Removes temporary files and old backups
7. **Log**: Records all operations for verification

## Security

- The script only downloads from the official [zhongfly/mpv-winbuild](https://github.com/zhongfly/mpv-winbuild) repository
- All downloads use HTTPS
- Backups are created before any changes
- The script requires explicit administrator privileges
- All operations are logged

## Uninstallation

To completely remove the auto-updater:

1. Uninstall the scheduled task:
   ```powershell
   .\Install-ScheduledTask.ps1 -Uninstall
   ```

2. (Optional) Restore original DLL from backup
3. Delete the script folder

## Credits

- MPV builds provided by [zhongfly/mpv-winbuild](https://github.com/zhongfly/mpv-winbuild)
- Based on the upstream [shinchiro/mpv-winbuild-cmake](https://github.com/shinchiro/mpv-winbuild-cmake)
- [MPV Player Project](https://mpv.io/)

## License

This script is provided as-is under the MIT License. See LICENSE file for details.

## Support

For issues related to:
- **This script**: Open an issue in this repository
- **MPV builds**: Check [mpv-winbuild issues](https://github.com/zhongfly/mpv-winbuild/issues)
- **Plex playback**: Contact [Plex Support](https://support.plex.tv/)

## Changelog

### Version 1.0.0 (2025-10-19)
- Initial release
- Automatic download and installation
- Backup management
- Scheduled task support
- Comprehensive logging
- Configuration file support
