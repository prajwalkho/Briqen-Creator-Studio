<#
.SYNOPSIS
  Windows 10/11 setup script for Briqen Creator Studio.
.DESCRIPTION
  Verifies Node.js, npm, Git, FFmpeg, and PostgreSQL/Docker, installs project dependencies,
  creates .env from .env.example with fresh local secrets, pushes the Drizzle schema,
  and seeds the 27 development demo accounts.
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts/setup.ps1
  powershell -ExecutionPolicy Bypass -File scripts/setup.ps1 -WithDocker
#>
[CmdletBinding()]
param(
  [switch]$WithDocker,
  [switch]$SkipDb,
  [switch]$SkipSeed
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Set-Location $RepoRoot

function Write-Step([string]$Message) {
  Write-Host "`n==> $Message" -ForegroundColor Cyan
}

function Write-Ok([string]$Message) {
  Write-Host "[OK] $Message" -ForegroundColor Green
}

function Write-Warn([string]$Message) {
  Write-Host "[WARN] $Message" -ForegroundColor Yellow
}

function Fail-Setup([string]$Message, [string]$Hint) {
  Write-Host "`n[ERROR] $Message" -ForegroundColor Red
  if ($Hint) {
    Write-Host "Hint: $Hint" -ForegroundColor Yellow
  }
  exit 1
}

Write-Host "=====================================================" -ForegroundColor Magenta
Write-Host " Briqen Creator Studio - Windows Developer Setup" -ForegroundColor Magenta
Write-Host "=====================================================" -ForegroundColor Magenta

# 1. Check Node.js & npm
Write-Step "Checking Node.js and npm..."
$nodeCmd = Get-Command node -ErrorAction SilentlyContinue
if (-not $nodeCmd) {
  Fail-Setup "Node.js is not installed or not in PATH." "Install Node.js LTS (v22+) via https://nodejs.org or run: winget install OpenJS.NodeJS.LTS"
}
$nodeVersionRaw = (& node -v).Trim()
$nodeMajor = [int](($nodeVersionRaw.TrimStart("v") -split "\.")[0])
if ($nodeMajor -lt 20) {
  Fail-Setup "Node.js $nodeVersionRaw is too old. Node.js 20+ (22 LTS recommended) is required." "Upgrade via: winget install OpenJS.NodeJS.LTS"
}
$npmCmd = Get-Command npm -ErrorAction SilentlyContinue
if (-not $npmCmd) {
  Fail-Setup "npm is not available in PATH." "Reinstall Node.js LTS from https://nodejs.org."
}
Write-Ok "Node.js $nodeVersionRaw and npm $(& npm -v) detected."

# 2. Check Git & FFmpeg
Write-Step "Checking Git and FFmpeg..."
if (Get-Command git -ErrorAction SilentlyContinue) {
  Write-Ok "Git detected: $(& git --version)"
} else {
  Write-Warn "Git not found in PATH. Recommended: winget install Git.Git"
}

if (Get-Command ffmpeg -ErrorAction SilentlyContinue) {
  $ffmpegLine = (& ffmpeg -version | Select-Object -First 1)
  Write-Ok "FFmpeg detected: $ffmpegLine"
} else {
  Write-Warn "FFmpeg not found in PATH. Video rendering & mock media synthesis require FFmpeg."
  Write-Warn "Install on Windows via: winget install Gyan.FFmpeg (then restart VS Code terminal)."
}

# 3. Install dependencies
Write-Step "Installing npm dependencies..."
& npm install
if ($LASTEXITCODE -ne 0) {
  Fail-Setup "npm install failed." "Verify internet connectivity and Node.js permissions, then re-run scripts/setup.ps1."
}
Write-Ok "Dependencies installed."

# 4. Prepare .env configuration
Write-Step "Checking .env environment configuration..."
$envPath = Join-Path $RepoRoot ".env"
$envExamplePath = Join-Path $RepoRoot ".env.example"
if (-not (Test-Path $envExamplePath)) {
  Fail-Setup ".env.example not found in repository root." "Ensure you are running from the Briqen Creator Studio repository."
}

if (-not (Test-Path $envPath)) {
  Copy-Item $envExamplePath $envPath
  Write-Ok "Created .env from .env.example."
} else {
  Write-Ok "Existing .env preserved."
}

# Populate empty local secrets and default DATABASE_URL when not already configured
$envContent = Get-Content $envPath -Raw
$updatedEnv = $false
if ($envContent -match '(?m)^#\s*DATABASE_URL=' -and $envContent -notmatch '(?m)^DATABASE_URL=' -and $envContent -notmatch '(?m)^SQL_HOST=') {
  $envContent = $envContent -replace '(?m)^#\s*(DATABASE_URL=.*)$', '$1'
  $updatedEnv = $true
}
if ($envContent -match '(?m)^JWT_ACCESS_SECRET\s*=\s*""\s*$') {
  $jwtSecret = (& node -e "console.log(require('crypto').randomBytes(32).toString('hex'))").Trim()
  $envContent = $envContent -replace '(?m)^JWT_ACCESS_SECRET\s*=\s*""\s*$', "JWT_ACCESS_SECRET=`"$jwtSecret`""
  $updatedEnv = $true
}
if ($envContent -match '(?m)^MEDIA_SIGNING_SECRET\s*=\s*""\s*$') {
  $mediaSecret = (& node -e "console.log(require('crypto').randomBytes(32).toString('hex'))").Trim()
  $envContent = $envContent -replace '(?m)^MEDIA_SIGNING_SECRET\s*=\s*""\s*$', "MEDIA_SIGNING_SECRET=`"$mediaSecret`""
  $updatedEnv = $true
}
if ($updatedEnv) {
  Set-Content -Path $envPath -Value $envContent -Encoding UTF8
  Write-Ok "Configured local DATABASE_URL, JWT_ACCESS_SECRET, and MEDIA_SIGNING_SECRET in .env."
}

# 5. Optional Docker Compose PostgreSQL + Redis
if ($WithDocker) {
  Write-Step "Starting PostgreSQL and Redis via Docker Compose..."
  $dockerCmd = Get-Command docker -ErrorAction SilentlyContinue
  if (-not $dockerCmd) {
    Fail-Setup "Docker CLI not found." "Install Docker Desktop or run without -WithDocker using a local PostgreSQL installation."
  }
  & docker compose up -d postgres redis
  if ($LASTEXITCODE -ne 0) {
    Fail-Setup "docker compose up failed." "Ensure Docker Desktop is running, then re-run scripts/setup.ps1 -WithDocker."
  }
  Write-Ok "Waiting 4 seconds for PostgreSQL container readiness..."
  Start-Sleep -Seconds 4
}

# 6. Push Drizzle PostgreSQL schema
if (-not $SkipDb) {
  Write-Step "Pushing database schema to PostgreSQL (npm run db:push)..."
  & npm run db:push
  if ($LASTEXITCODE -ne 0) {
    Fail-Setup "Database schema push failed." "Verify PostgreSQL is running and DATABASE_URL (or SQL_HOST/SQL_USER/SQL_PASSWORD/SQL_DB_NAME) in .env is correct. Or run: scripts/setup.ps1 -WithDocker"
  }
  Write-Ok "PostgreSQL schema synchronized."
} else {
  Write-Warn "Skipped database push (-SkipDb)."
}

# 7. Seed 27 demo accounts
if (-not $SkipDb -and -not $SkipSeed) {
  Write-Step "Seeding 27 development demo accounts (npm run seed:demo)..."
  & npm run seed:demo
  if ($LASTEXITCODE -ne 0) {
    Fail-Setup "Demo account seeding failed." "Check PostgreSQL logs and ENABLE_DEMO_ACCOUNTS in .env."
  }
  Write-Ok "Demo accounts ready."
} elseif ($SkipSeed) {
  Write-Warn "Skipped demo seeding (-SkipSeed)."
}

Write-Host "`n=====================================================" -ForegroundColor Green
Write-Host " Setup Complete!" -ForegroundColor Green
Write-Host " Next step: powershell -ExecutionPolicy Bypass -File scripts/start.ps1" -ForegroundColor Green
Write-Host "=====================================================" -ForegroundColor Green
