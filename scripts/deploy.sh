#!/bin/bash

# FocusDrive Deployment Script
# Usage: ./deploy.sh [branch]

set -e

# Configuration
APP_DIR="/home/ubuntu/FocusDriveAdmin"
APP_NAME="focusdrive-api"
BRANCH="${1:-main}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}→ $1${NC}"
}

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Pre-deployment checks
print_info "Running pre-deployment checks..."

if [ ! -d "$APP_DIR" ]; then
    print_error "Application directory not found: $APP_DIR"
    exit 1
fi

if ! command_exists pm2; then
    print_error "PM2 is not installed"
    exit 1
fi

if ! command_exists node; then
    print_error "Node.js is not installed"
    exit 1
fi

print_success "Pre-deployment checks passed"

# Navigate to app directory
cd "$APP_DIR"

# Create backup of current version
print_info "Creating backup of current version..."
if [ -d "dist" ]; then
    BACKUP_DIR="dist.backup.$(date +%Y%m%d_%H%M%S)"
    cp -r dist "$BACKUP_DIR"
    print_success "Backup created: $BACKUP_DIR"
fi

# Pull latest code
print_info "Pulling latest code from branch: $BRANCH..."
git fetch origin
git checkout "$BRANCH"
git pull origin "$BRANCH"
print_success "Code updated"

# Install dependencies
print_info "Installing dependencies..."
npm ci --production
print_success "Dependencies installed"

# Run database migrations (if any)
# Uncomment if you have migrations
# print_info "Running database migrations..."
# npm run migrate
# print_success "Migrations completed"

# Build application
print_info "Building application..."
npm run build
print_success "Build completed"

# Run tests (optional, uncomment if needed)
# print_info "Running tests..."
# npm test
# print_success "Tests passed"

# Reload PM2 process
print_info "Reloading PM2 process..."
pm2 reload "$APP_NAME" --update-env
print_success "Application reloaded"

# Wait for application to start
print_info "Waiting for application to start..."
sleep 5

# Health check
print_info "Running health check..."
if curl -f http://localhost:5000/health > /dev/null 2>&1; then
    print_success "Health check passed"
else
    print_error "Health check failed!"
    print_info "Rolling back to previous version..."

    if [ -n "$BACKUP_DIR" ] && [ -d "$BACKUP_DIR" ]; then
        rm -rf dist
        mv "$BACKUP_DIR" dist
        pm2 reload "$APP_NAME"
        print_success "Rollback completed"
    fi

    exit 1
fi

# Show PM2 status
print_info "Current PM2 status:"
pm2 list

# Show logs (last 20 lines)
print_info "Recent logs:"
pm2 logs "$APP_NAME" --lines 20 --nostream

# Cleanup old backups (keep last 5)
print_info "Cleaning up old backups..."
ls -dt dist.backup.* 2>/dev/null | tail -n +6 | xargs -r rm -rf
print_success "Old backups cleaned up"

print_success "Deployment completed successfully!"

# Optional: Send notification
if [ -n "$SLACK_WEBHOOK_URL" ]; then
    curl -X POST -H 'Content-type: application/json' \
        --data "{\"text\":\"✅ Deployment to production completed successfully (branch: $BRANCH)\"}" \
        "$SLACK_WEBHOOK_URL" > /dev/null 2>&1
fi
