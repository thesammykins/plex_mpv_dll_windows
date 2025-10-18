<#
.SYNOPSIS
    Installs or updates the Windows Scheduled Task for automatic Plex MPV updates.

.DESCRIPTION
    This script creates a Windows Scheduled Task that runs the Update-PlexMpv.ps1
    script on a regular schedule. The task runs with elevated privileges to allow
    modifications to the Plex installation directory.

.PARAMETER Schedule
    Update schedule: Daily, Weekly, or AtStartup

.PARAMETER Time
    Time to run the update (for Daily/Weekly schedules). Default: 3:00 AM

.PARAMETER DayOfWeek
    Day of week for weekly updates. Default: Sunday

.PARAMETER Uninstall
    Removes the scheduled task instead of installing it

.EXAMPLE
    .\Install-ScheduledTask.ps1
    Installs with default settings (Weekly on Sunday at 3:00 AM)

.EXAMPLE
    .\Install-ScheduledTask.ps1 -Schedule Daily -Time "02:00"
    Runs daily at 2:00 AM

.EXAMPLE
    .\Install-ScheduledTask.ps1 -Uninstall
    Removes the scheduled task

.NOTES
    Requires Administrator privileges
#>

[CmdletBinding()]
param(
    [Parameter()]
    [ValidateSet('Daily', 'Weekly', 'AtStartup')]
    [string]$Schedule = 'Weekly',

    [Parameter()]
    [string]$Time = '03:00',

    [Parameter()]
    [ValidateSet('Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday')]
    [string]$DayOfWeek = 'Sunday',

    [Parameter()]
    [switch]$Uninstall
)

#Requires -RunAsAdministrator

$TaskName = "Update Plex MPV Library"
$TaskPath = "\PlexMaintenance\"
$ScriptPath = Join-Path $PSScriptRoot "Update-PlexMpv.ps1"

function Write-ColorOutput {
    param(
        [string]$Message,
        [string]$Color = 'White'
    )
    Write-Host $Message -ForegroundColor $Color
}

function Test-ScriptExists {
    if (-not (Test-Path $ScriptPath)) {
        Write-ColorOutput "Error: Update-PlexMpv.ps1 not found at: $ScriptPath" -Color Red
        Write-ColorOutput "Please ensure the script is in the same directory as this installer." -Color Yellow
        return $false
    }
    return $true
}

function Remove-ScheduledTask {
    Write-ColorOutput "Checking for existing scheduled task..." -Color Cyan

    $existingTask = Get-ScheduledTask -TaskName $TaskName -TaskPath $TaskPath -ErrorAction SilentlyContinue

    if ($existingTask) {
        try {
            Unregister-ScheduledTask -TaskName $TaskName -TaskPath $TaskPath -Confirm:$false
            Write-ColorOutput "Successfully removed scheduled task: $TaskName" -Color Green
            return $true
        }
        catch {
            Write-ColorOutput "Failed to remove scheduled task: $_" -Color Red
            return $false
        }
    }
    else {
        Write-ColorOutput "No scheduled task found to remove." -Color Yellow
        return $true
    }
}

function Install-ScheduledTask {
    Write-ColorOutput "`n======================================" -Color Cyan
    Write-ColorOutput "Plex MPV Auto-Updater - Task Installer" -Color Cyan
    Write-ColorOutput "======================================`n" -Color Cyan

    # Validate script exists
    if (-not (Test-ScriptExists)) {
        return $false
    }

    # Remove existing task if present
    $existingTask = Get-ScheduledTask -TaskName $TaskName -TaskPath $TaskPath -ErrorAction SilentlyContinue
    if ($existingTask) {
        Write-ColorOutput "Removing existing scheduled task..." -Color Yellow
        Unregister-ScheduledTask -TaskName $TaskName -TaskPath $TaskPath -Confirm:$false | Out-Null
    }

    try {
        # Create task action
        $action = New-ScheduledTaskAction `
            -Execute 'PowerShell.exe' `
            -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$ScriptPath`"" `
            -WorkingDirectory $PSScriptRoot

        # Create task trigger based on schedule
        switch ($Schedule) {
            'Daily' {
                $trigger = New-ScheduledTaskTrigger -Daily -At $Time
                $scheduleDesc = "daily at $Time"
            }
            'Weekly' {
                $trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek $DayOfWeek -At $Time
                $scheduleDesc = "weekly on $DayOfWeek at $Time"
            }
            'AtStartup' {
                $trigger = New-ScheduledTaskTrigger -AtStartup
                $scheduleDesc = "at system startup"
            }
        }

        # Create task principal (run with highest privileges)
        $principal = New-ScheduledTaskPrincipal `
            -UserId "SYSTEM" `
            -LogonType ServiceAccount `
            -RunLevel Highest

        # Task settings
        $settings = New-ScheduledTaskSettingsSet `
            -AllowStartIfOnBatteries `
            -DontStopIfGoingOnBatteries `
            -StartWhenAvailable `
            -ExecutionTimeLimit (New-TimeSpan -Hours 1) `
            -RestartCount 3 `
            -RestartInterval (New-TimeSpan -Minutes 5)

        # Register the task
        $task = Register-ScheduledTask `
            -TaskName $TaskName `
            -TaskPath $TaskPath `
            -Action $action `
            -Trigger $trigger `
            -Principal $principal `
            -Settings $settings `
            -Description "Automatically updates Plex's libmpv-2.dll with the latest version from mpv-winbuild"

        Write-ColorOutput "`n✓ Scheduled task installed successfully!" -Color Green
        Write-ColorOutput "`nTask Details:" -Color Cyan
        Write-ColorOutput "  Name: $TaskName" -Color White
        Write-ColorOutput "  Schedule: $scheduleDesc" -Color White
        Write-ColorOutput "  Script: $ScriptPath" -Color White
        Write-ColorOutput "  User: SYSTEM (runs with elevated privileges)" -Color White

        # Show next run time
        $nextRun = (Get-ScheduledTask -TaskName $TaskName -TaskPath $TaskPath).Triggers[0].StartBoundary
        if ($nextRun) {
            Write-ColorOutput "  Next Run: $nextRun" -Color White
        }

        Write-ColorOutput "`nYou can manage this task in Task Scheduler or by running:" -Color Yellow
        Write-ColorOutput "  Get-ScheduledTask -TaskName '$TaskName'" -Color Gray
        Write-ColorOutput "`nTo uninstall, run:" -Color Yellow
        Write-ColorOutput "  .\Install-ScheduledTask.ps1 -Uninstall" -Color Gray

        return $true
    }
    catch {
        Write-ColorOutput "`n✗ Failed to install scheduled task:" -Color Red
        Write-ColorOutput $_.Exception.Message -Color Red
        return $false
    }
}

function Show-TaskInfo {
    $task = Get-ScheduledTask -TaskName $TaskName -TaskPath $TaskPath -ErrorAction SilentlyContinue

    if ($task) {
        Write-ColorOutput "`n======================================" -Color Cyan
        Write-ColorOutput "Current Scheduled Task Configuration" -Color Cyan
        Write-ColorOutput "======================================`n" -Color Cyan

        $info = Get-ScheduledTaskInfo -TaskName $TaskName -TaskPath $TaskPath

        Write-ColorOutput "Task Name: $($task.TaskName)" -Color White
        Write-ColorOutput "Status: $($task.State)" -Color $(if ($task.State -eq 'Ready') { 'Green' } else { 'Yellow' })
        Write-ColorOutput "Last Run: $($info.LastRunTime)" -Color White
        Write-ColorOutput "Last Result: $($info.LastTaskResult)" -Color $(if ($info.LastTaskResult -eq 0) { 'Green' } else { 'Red' })
        Write-ColorOutput "Next Run: $($info.NextRunTime)" -Color White

        Write-ColorOutput "`nTo run the task manually:" -Color Yellow
        Write-ColorOutput "  Start-ScheduledTask -TaskName '$TaskName' -TaskPath '$TaskPath'" -Color Gray
    }
    else {
        Write-ColorOutput "`nNo scheduled task found." -Color Yellow
        Write-ColorOutput "Run this script without -Uninstall to install it." -Color Gray
    }
}

# Main execution
Write-Host ""

if ($Uninstall) {
    $result = Remove-ScheduledTask
    exit ($result ? 0 : 1)
}
else {
    $result = Install-ScheduledTask

    if ($result) {
        Write-ColorOutput "`n" -Color White
        $response = Read-Host "Would you like to run the update now? (Y/N)"
        if ($response -eq 'Y' -or $response -eq 'y') {
            Write-ColorOutput "`nRunning update..." -Color Cyan
            & $ScriptPath
        }
        else {
            Write-ColorOutput "`nUpdate will run automatically according to the schedule." -Color Green
        }
    }

    exit ($result ? 0 : 1)
}
