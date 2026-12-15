# LogiBrain local deadman (Windows Task Scheduler, every 10 min)
# Covers the residual gap: ECS OS hang / network cut that platform metrics cannot detect.
# 3 consecutive failures (30 min) -> open GitHub issue; recovery -> close it.
$ErrorActionPreference = 'SilentlyContinue'
$url   = 'https://yunliyuan.cn/api/v1/health'
$repo  = 'yigenfeng0707-netizen/logibrain-heartbeat'
$stateDir  = Join-Path $env:LOCALAPPDATA 'logibrain-deadman'
$stateFile = Join-Path $stateDir 'state.json'
$logFile   = Join-Path $stateDir 'deadman.log'
$failThreshold = 3

New-Item -ItemType Directory -Force -Path $stateDir | Out-Null
$state = [pscustomobject]@{ fails = 0; issue = $null }
if (Test-Path $stateFile) {
    try { $state = Get-Content $stateFile -Raw | ConvertFrom-Json } catch {}
}

$code = 0
try {
    $resp = Invoke-WebRequest -Uri $url -Method GET -TimeoutSec 20 -UseBasicParsing
    $code = [int]$resp.StatusCode
} catch {
    if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode } else { $code = 0 }
}

$now = (Get-Date).ToString('u')
if ($code -eq 200) {
    if ($state.issue) {
        gh issue close $state.issue -R $repo -c "Recovery: health check returned 200 at $now (local deadman)" 2>&1 | Out-Null
    }
    $state.fails = 0
    $state.issue = $null
} else {
    $state.fails = [int]$state.fails + 1
    if ($state.fails -ge $failThreshold -and -not $state.issue) {
        $body = "Local deadman (Windows Task Scheduler) detected persistent failure.`n`n- Endpoint: $url`n- HTTP code: $code`n- Consecutive failures: $($state.fails)`n- Time: $now`n`nThis covers the gap where the ECS is unreachable (OS hang / network cut) that Alibaba Cloud platform metrics cannot detect. Service-level alerts (Prometheus) are separate."
        $out = gh issue create -R $repo --title "[local-deadman] yunliyuan.cn health check failing (HTTP $code)" --body $body 2>&1
        if ($out -match '/issues/(\d+)') { $state.issue = [int]$Matches[1] }
    }
}

if ((Test-Path $logFile) -and ((Get-Item $logFile).Length -gt 1MB)) { Remove-Item $logFile -Force }
Add-Content -Path $logFile -Value "$now code=$code fails=$($state.fails) issue=$($state.issue)"
$state | ConvertTo-Json | Set-Content -Path $stateFile -Encoding UTF8
