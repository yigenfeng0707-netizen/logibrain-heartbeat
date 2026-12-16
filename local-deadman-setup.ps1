# One-shot setup: register the LogiBrain local deadman scheduled task.
$src = "$env:LOCALAPPDATA\logibrain-deadman\local-deadman.ps1"
if ($env:DEADMAN_SRC -and (Test-Path $env:DEADMAN_SRC)) {
    # always refresh the deployed copy from the repo working copy
    Copy-Item $env:DEADMAN_SRC $src -Force
}
if (-not (Test-Path $src)) {
    Write-Error "source script not found: $src"; exit 1
}
$action   = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$src`""
$trigger  = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 10) -RepetitionDuration (New-TimeSpan -Days 3650)
# AllowStartIfOnBatteries: laptop on battery would not start tasks by default
# (root cause of 8 missed runs on 2026-12-16)
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
Register-ScheduledTask -TaskName 'LogiBrain-LocalDeadman' -Action $action -Trigger $trigger -Settings $settings -Force | Out-Null
Write-Output ("registered: " + (Get-ScheduledTask -TaskName 'LogiBrain-LocalDeadman').Actions.Arguments)
Start-ScheduledTask -TaskName 'LogiBrain-LocalDeadman'
Write-Output "task started"
