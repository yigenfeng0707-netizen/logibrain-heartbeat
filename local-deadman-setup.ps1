# One-shot setup: register the LogiBrain local deadman scheduled task.
$src = "$env:LOCALAPPDATA\logibrain-deadman\local-deadman.ps1"
if (-not (Test-Path $src)) {
    # first deployment: copy from repo working copy passed as $env:DEADMAN_SRC
    if ($env:DEADMAN_SRC -and (Test-Path $env:DEADMAN_SRC)) {
        Copy-Item $env:DEADMAN_SRC $src -Force
    } else {
        Write-Error "source script not found: $src"; exit 1
    }
}
$action   = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$src`""
$trigger  = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 10) -RepetitionDuration (New-TimeSpan -Days 3650)
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
Register-ScheduledTask -TaskName 'LogiBrain-LocalDeadman' -Action $action -Trigger $trigger -Settings $settings -Force | Out-Null
Write-Output ("registered: " + (Get-ScheduledTask -TaskName 'LogiBrain-LocalDeadman').Actions.Arguments)
Start-ScheduledTask -TaskName 'LogiBrain-LocalDeadman'
Write-Output "task started"
