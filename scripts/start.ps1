<#
.SYNOPSIS
  Starts Briqen Creator Studio locally on Windows 10/11.
.DESCRIPTION
  Validates prerequisites and .env, launches the unified Express + Vite dev server
  on port 3000 (foreground by default, or detached with -Background), and prints
  local application, health, Admin, and Owner Console URLs.
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts/start.ps1
  powershell -ExecutionPolicy Bypass -File scripts/start.ps1 -Background
#>
[CmdletBinding()]
param(
  [switch]$Background,
  [switch]$Production
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$PidFile = Join-Path $RepoRoot ".briqen-dev.pid"
Set-Location $RepoRoot

function Fail-Start([string]$Message, [string]$Hint) {
  Write-Host "`n[ERROR] $Message" -ForegroundColor Red
  if ($Hint) {
    Write-Host "Hint: $Hint" -ForegroundColor Yellow
  }
  exit 1
}

if (-not (Test-Path (Join-Path $RepoRoot "node_modules"))) {
  Fail-Start "node_modules directory not found." "Run scripts/setup.ps1 first (or npm install)."
}

if (-not (Test-Path (Join-Path $RepoRoot ".env"))) {
  Fail-Start ".env file not found." "Run scripts/setup.ps1 or copy .env.example to .env."
}

$port = 3000
$envLines = Get-Content (Join-Path $RepoRoot ".env")
foreach ($line in $envLines) {
  if ($line -match '^\s*PORT\s*=\s*"?(\d+)"?\s*$') {
    $port = [int]$Matches[1]
  }
}

# Check if port is already occupied
$portInUse = $false
try {
  $conn = Test-NetConnection -ComputerName "127.0.0.1" -Port $port -WarningAction SilentlyContinue
  if ($conn.TcpTestSucceeded) {
    $portInUse = $true
  }
} catch {
  $portInUse = $false
}

if ($portInUse) {
  Fail-Start "Port $port is already in use." "Run scripts/stop.ps1 first or change PORT in .env."
}

if ($Production) {
  Write-Host "Building production frontend (npm run build)..." -ForegroundColor Cyan
  & npm run build
  if ($LASTEXITCODE -ne 0) {
    Fail-Start "Production build failed." "Inspect TypeScript/Vite errors above."
  }
}

$npmScript = if ($Production) { "start" } else { "dev" }

if ($Background) {
  Write-Host "Starting Briqen Creator Studio in background (npm run $npmScript)..." -ForegroundColor Cyan
  $proc = Start-Process -FilePath "npm.cmd" -ArgumentList "run", $npmScript -WorkingDirectory $RepoRoot -PassThru -WindowStyle Hidden
  Set-Content -Path $PidFile -Value $proc.Id -Encoding ASCII

  $ready = $false
  for ($i = 0; $i -lt 25; $i++) {
    Start-Sleep -Milliseconds 600
    if ($proc.HasExited) {
      Remove-Item $PidFile -ErrorAction SilentlyContinue
      Fail-Start "Server process exited unexpectedly (exit code $($proc.ExitCode))." "Run without -Background to inspect full console output."
    }
    try {
      $resp = Invoke-WebRequest -Uri "http://127.0.0.1:$port/health" -UseBasicParsing -TimeoutSec 2
      if ($resp.StatusCode -eq 200) {
        $ready = $true
        break
      }
    } catch {
      # keep waiting until server listens
    }
  }

  Write-Host "`nBriqen Creator Studio started (PID $($proc.Id))." -ForegroundColor Green
  if (-not $ready) {
    Write-Host "[WARN] Server process is running, but /health has not yet returned 200 (check PostgreSQL/FFmpeg)." -ForegroundColor Yellow
  }
  Write-Host "  App URL:       http://localhost:$port" -ForegroundColor Cyan
  Write-Host "  Health Check:  http://localhost:$port/health" -ForegroundColor Cyan
  Write-Host "  Admin Panel:   http://localhost:$port/admin" -ForegroundColor Cyan
  Write-Host "  Owner Console: http://localhost:$port/owner" -ForegroundColor Cyan
  Write-Host "  Stop server:   powershell -ExecutionPolicy Bypass -File scripts/stop.ps1" -ForegroundColor Gray
  exit 0
}

Write-Host "Starting Briqen Creator Studio (npm run $npmScript)..." -ForegroundColor Cyan
Write-Host "  App URL:       http://localhost:$port" -ForegroundColor Green
Write-Host "  Health Check:  http://localhost:$port/health" -ForegroundColor Green
Write-Host "  Admin Panel:   http://localhost:$port/admin" -ForegroundColor Green
Write-Host "  Owner Console: http://localhost:$port/owner" -ForegroundColor Green
Write-Host "Press Ctrl+C to stop.`n" -ForegroundColor Gray

& npm run $npmScript
