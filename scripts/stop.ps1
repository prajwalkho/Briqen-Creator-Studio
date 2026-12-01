<#
.SYNOPSIS
  Safely stops Briqen Creator Studio processes started by scripts/start.ps1.
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts/stop.ps1
  powershell -ExecutionPolicy Bypass -File scripts/stop.ps1 -Docker
#>
[CmdletBinding()]
param(
  [switch]$Docker
)

$ErrorActionPreference = "Continue"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$PidFile = Join-Path $RepoRoot ".briqen-dev.pid"

if (Test-Path $PidFile) {
  $pidRaw = (Get-Content $PidFile -Raw).Trim()
  if ($pidRaw -match '^\d+$') {
    $targetPid = [int]$pidRaw
    $proc = Get-Process -Id $targetPid -ErrorAction SilentlyContinue
    if ($proc) {
      Write-Host "Stopping Briqen Creator Studio process tree (PID $targetPid)..." -ForegroundColor Cyan
      & taskkill /PID $targetPid /T /F | Out-Null
      Write-Host "[OK] Stopped PID $targetPid." -ForegroundColor Green
    } else {
      Write-Host "[INFO] Process $targetPid is no longer running." -ForegroundColor Yellow
    }
  }
  Remove-Item $PidFile -ErrorAction SilentlyContinue
} else {
  Write-Host "[INFO] No .briqen-dev.pid file found. Checking for repo tsx/server.ts processes..." -ForegroundColor Yellow
  $escapedRoot = [Regex]::Escape($RepoRoot)
  $candidates = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object {
    $_.CommandLine -and ($_.CommandLine -match $escapedRoot) -and ($_.CommandLine -match 'server\.ts')
  }
  foreach ($c in $candidates) {
    Write-Host "Stopping Briqen server process PID $($c.ProcessId)..." -ForegroundColor Cyan
    & taskkill /PID $($c.ProcessId) /T /F | Out-Null
  }
}

if ($Docker) {
  Write-Host "Stopping Docker Compose PostgreSQL and Redis containers..." -ForegroundColor Cyan
  Push-Location $RepoRoot
  & docker compose stop
  Pop-Location
}

Write-Host "[OK] Stop sequence complete." -ForegroundColor Green
