#!/bin/bash

# Deployment script for Household Tracker
# This script builds and runs the application using Docker Compose

set -e

echo "🏠 Household Tracker - Deployment"
echo "======================================"

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    echo "❌ Docker is not running. Please start Docker Desktop and try again."
    exit 1
fi
echo "✅ Docker is running"

# Check if Docker Compose is available (v2 plugin or v1 standalone)
if docker compose version &> /dev/null; then
    COMPOSE="docker compose"
elif command -v docker-compose &> /dev/null; then
    COMPOSE="docker-compose"
else
    echo "❌ Docker Compose is not available. Please install Docker Compose and try again."
    exit 1
fi
echo "✅ Docker Compose is available ($COMPOSE)"

# Check if .env file exists
if [ ! -f .env ]; then
    echo "⚠️  .env file not found. Copying from .env.example..."
    if [ -f .env.example ]; then
        cp .env.example .env
        echo "📝 Please edit the .env file with your actual values before running again."
        echo "   Required variables: SECRET, APP_USERNAME, APP_PASSWORD (unless AUTH_DISABLED=true)"
        exit 1
    else
        echo "❌ .env.example file not found. Please create a .env file with required variables."
        exit 1
    fi
fi

# Parse command line arguments
CLEAN=false
while [[ $# -gt 0 ]]; do
    case $1 in
        --clean)
            CLEAN=true
            shift
            ;;
        *)
            echo "Unknown option: $1"
            echo "Usage: $0 [--clean]"
            exit 1
            ;;
    esac
done

# Clean up if requested
if [ "$CLEAN" = true ]; then
    echo "🧹 Cleaning up existing resources..."
    $COMPOSE down --volumes --remove-orphans || true
    $COMPOSE rm -f || true
fi

# Ensure the externally-managed proxy network exists (no-op on the server,
# where the nginx setup creates it)
docker network inspect proxy > /dev/null 2>&1 || docker network create proxy > /dev/null

# Build and start the application
echo "Building and starting the application..."
$COMPOSE up --build -d

# Wait for the application to start
echo "⏳ Waiting for application to start..."
sleep 5

# Check if the application is running
if $COMPOSE ps | grep -q "household-tracker.*Up"; then
    echo "✅ Application started successfully!"
    echo ""
    if $COMPOSE port household-tracker 8080 2>/dev/null | grep -Eq '^(0\.0\.0\.0|127\.0\.0\.1|\[::\]|\[::1\]):8080$'; then
        echo "🌐 Access your application at: http://localhost:8080 (on this host) or via your reverse proxy"
        echo "📊 Health check: http://localhost:8080/api/health"

        # Try to open browser (Linux/macOS)
        if command -v xdg-open &> /dev/null; then
            xdg-open http://localhost:8080 2>/dev/null || true
        elif command -v open &> /dev/null; then
            open http://localhost:8080 2>/dev/null || true
        fi
    else
        echo "🌐 Access your application via your reverse proxy."
        echo "📊 Container health: docker inspect --format='{{.State.Health.Status}}' \$($COMPOSE ps -q household-tracker)"
    fi
    echo ""
    echo "📝 To view logs: $COMPOSE logs -f"
    echo "🛑 To stop: $COMPOSE down"
    echo "🗑️  To clean up completely: $COMPOSE down --volumes"
else
    echo "❌ Failed to start the application"
    echo "📝 Check logs with: $COMPOSE logs"
    echo "📝 Check status with: $COMPOSE ps"
    exit 1
fi
