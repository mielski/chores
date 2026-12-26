# Deployment script for Household Tracker (PowerShell)
# This script builds and runs the application using Docker Compose

param(
    [switch]$Clean = $false
)

Write-Host "🏠 Household Tracker - Deployment" -ForegroundColor Green
Write-Host "======================================" -ForegroundColor Green

# Check if Docker is running
try {
    docker info | Out-Null
    Write-Host "✅ Docker is running" -ForegroundColor Green
} catch {
    Write-Host "❌ Docker is not running. Please start Docker Desktop and try again." -ForegroundColor Red
    exit 1
}

# Check if Docker Compose is available (v2 plugin or v1 standalone)
docker compose version 2>$null | Out-Null
if ($LASTEXITCODE -eq 0) {
    $composeCommand = "docker"
    $composeArgs = @("compose")
    $composeDisplay = "docker compose"
} elseif (Get-Command docker-compose -ErrorAction SilentlyContinue) {
    $composeCommand = "docker-compose"
    $composeArgs = @()
    $composeDisplay = "docker-compose"
} else {
    Write-Host "❌ Docker Compose is not available. Please install Docker Compose and try again." -ForegroundColor Red
    exit 1
}
Write-Host "✅ Docker Compose is available ($composeDisplay)" -ForegroundColor Green

# Check if .env file exists
if (-not (Test-Path ".env")) {
    Write-Host "⚠️  .env file not found. Copying from .env.example..." -ForegroundColor Yellow
    if (Test-Path ".env.example") {
        Copy-Item ".env.example" ".env"
        Write-Host "📝 Please edit the .env file with your actual values before running again." -ForegroundColor Yellow
        Write-Host "   Required variables: SECRET, APP_USERNAME, APP_PASSWORD (unless AUTH_DISABLED=true)" -ForegroundColor Yellow
        exit 1
    } else {
        Write-Host "❌ .env.example file not found. Please create a .env file with required variables." -ForegroundColor Red
        exit 1
    }
}

# Clean up if requested
if ($Clean) {
    Write-Host "🧹 Cleaning up existing resources..." -ForegroundColor Yellow
    & $composeCommand @composeArgs down --volumes --remove-orphans
    & $composeCommand @composeArgs rm -f
}

# Ensure the externally-managed proxy network exists (no-op on the server,
# where the nginx setup creates it)
docker network inspect proxy 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) { docker network create proxy | Out-Null }

# Build and start the application
Write-Host "Building and starting the application..." -ForegroundColor Blue
& $composeCommand @composeArgs up --build -d

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Failed to start the application" -ForegroundColor Red
    Write-Host "📝 Check logs with: $composeDisplay logs" -ForegroundColor Yellow
    exit 1
}

# Wait for the application to start
Write-Host "⏳ Waiting for application to start..." -ForegroundColor Yellow
Start-Sleep 5

# Check if the application is running
$running = & $composeCommand @composeArgs ps --services --filter "status=running" | Select-String "household-tracker"

if ($running) {
    Write-Host "✅ Application started successfully!" -ForegroundColor Green
    Write-Host ""
    $publishedPorts = & $composeCommand @composeArgs port household-tracker 8080 2>$null
    $localPort = $publishedPorts | Where-Object { $_ -match '^(127\.0\.0\.1|0\.0\.0\.0|\[::1\]|\[::\]|::|::1):(\d+)$' } | Select-Object -First 1
    if ($localPort -match ':(\d+)$') {
        $localUrl = "http://localhost:$($Matches[1])"
        Write-Host "🌐 Access your application at: $localUrl" -ForegroundColor Cyan
        Write-Host "📊 Health check: $localUrl/api/health" -ForegroundColor Cyan
        try {
            Start-Process $localUrl
        } catch {
            Write-Host "ℹ️  Could not automatically open browser" -ForegroundColor Gray
        }
    } else {
        Write-Host "🌐 Access your application via your reverse proxy" -ForegroundColor Cyan
        Write-Host "📊 Check container health with: $composeDisplay ps" -ForegroundColor Cyan
    }
    Write-Host ""
    Write-Host "📝 To view logs: $composeDisplay logs -f" -ForegroundColor Yellow
    Write-Host "🛑 To stop: $composeDisplay down" -ForegroundColor Yellow
    Write-Host "🗑️  To clean up completely: $composeDisplay down --volumes" -ForegroundColor Yellow
} else {
    Write-Host "❌ Failed to start the application" -ForegroundColor Red
    Write-Host "📝 Check logs with: $composeDisplay logs" -ForegroundColor Yellow
    Write-Host "📝 Check status with: $composeDisplay ps" -ForegroundColor Yellow
    exit 1
}
