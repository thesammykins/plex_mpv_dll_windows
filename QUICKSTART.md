# Quick Start Guide

Get your Plex MPV Auto-Updater running in 5 minutes!

## Prerequisites

1. **Install 7-Zip**: Download from [7-zip.org](https://www.7-zip.org/) and install
2. **Close Plex**: Make sure Plex for Windows is not running

## Installation

### Option 1: Double-Click Method (Easiest)

1. Right-click `Update-Now.bat` → **Run as Administrator**
2. Wait for the update to complete
3. Right-click `Install-Task.bat` → **Run as Administrator** (for automatic updates)
4. Restart Plex

### Option 2: PowerShell Method

Open PowerShell as Administrator:

```powershell
# Run initial update
.\Update-PlexMpv.ps1

# Install automatic weekly updates
.\Install-ScheduledTask.ps1
```

## Verify It Works

After running the update:

1. Check the `logs` folder - you should see a new log file
2. Check the `backups` folder - your old DLL should be backed up
3. Restart Plex and play a video

## Automatic Updates

The scheduled task will automatically:
- Run every Sunday at 3:00 AM
- Download the latest libmpv-2.dll
- Back up your current version
- Install the update

You don't need to do anything else!

## Need Help?

- Read the full [README.md](README.md) for detailed documentation
- Check the logs in the `logs` folder
- Restore from backup if something goes wrong (see README.md)

## Next Steps

- Customize settings in `config.json`
- Check Task Scheduler to verify the task is installed
- Review logs after the first automatic update

That's it! Your Plex installation will now stay up-to-date with the latest MPV improvements.
