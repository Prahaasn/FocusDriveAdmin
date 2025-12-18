#!/bin/bash

# FocusDrive Health Check Script
# Usage: ./health-check.sh [url]

set -e

# Configuration
API_URL="${1:-http://localhost:5000}"
HEALTH_ENDPOINT="$API_URL/health"
METRICS_ENDPOINT="$API_URL/metrics"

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

print_info "Running health checks for: $API_URL"
echo ""

# Check health endpoint
print_info "Checking health endpoint..."
HEALTH_RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" "$HEALTH_ENDPOINT")

if [ "$HEALTH_RESPONSE" -eq 200 ]; then
    print_success "Health endpoint is healthy (HTTP $HEALTH_RESPONSE)"

    # Get detailed health info
    HEALTH_DATA=$(curl -s "$HEALTH_ENDPOINT")
    echo "$HEALTH_DATA" | jq '.' 2>/dev/null || echo "$HEALTH_DATA"
else
    print_error "Health endpoint failed (HTTP $HEALTH_RESPONSE)"
    exit 1
fi

echo ""

# Check metrics endpoint (if available)
print_info "Checking metrics endpoint..."
METRICS_RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" "$METRICS_ENDPOINT")

if [ "$METRICS_RESPONSE" -eq 200 ]; then
    print_success "Metrics endpoint is available (HTTP $METRICS_RESPONSE)"

    # Get basic metrics
    METRICS_DATA=$(curl -s "$METRICS_ENDPOINT")
    echo "$METRICS_DATA" | jq '.' 2>/dev/null || echo "$METRICS_DATA"
else
    print_info "Metrics endpoint not available or restricted (HTTP $METRICS_RESPONSE)"
fi

echo ""

# Check response time
print_info "Checking response time..."
RESPONSE_TIME=$(curl -s -o /dev/null -w "%{time_total}" "$HEALTH_ENDPOINT")
RESPONSE_TIME_MS=$(echo "$RESPONSE_TIME * 1000" | bc)

if (( $(echo "$RESPONSE_TIME < 1" | bc -l) )); then
    print_success "Response time is good: ${RESPONSE_TIME_MS}ms"
else
    print_error "Response time is slow: ${RESPONSE_TIME_MS}ms"
fi

echo ""

# Check PM2 status (if running on same machine)
if command -v pm2 >/dev/null 2>&1; then
    print_info "Checking PM2 status..."
    pm2 list
    echo ""

    # Check memory and CPU usage
    print_info "PM2 resource usage:"
    pm2 show focusdrive-api 2>/dev/null | grep -E "memory|cpu" || print_info "PM2 app not found"
fi

echo ""

# Check database connection (if psql is available)
if command -v psql >/dev/null 2>&1 && [ -n "$DATABASE_URL" ]; then
    print_info "Checking database connection..."
    if psql "$DATABASE_URL" -c "SELECT 1;" >/dev/null 2>&1; then
        print_success "Database connection successful"
    else
        print_error "Database connection failed"
    fi
fi

echo ""

# Check Redis connection (if redis-cli is available)
if command -v redis-cli >/dev/null 2>&1; then
    print_info "Checking Redis connection..."
    if redis-cli ping >/dev/null 2>&1; then
        print_success "Redis connection successful"
    else
        print_error "Redis connection failed"
    fi
fi

echo ""

# Check disk space
print_info "Checking disk space..."
df -h / | tail -n 1 | awk '{
    usage = int($5);
    if (usage > 90) {
        print "\033[0;31m✗ Disk usage critical: " $5 "\033[0m";
    } else if (usage > 80) {
        print "\033[1;33m⚠ Disk usage high: " $5 "\033[0m";
    } else {
        print "\033[0;32m✓ Disk usage normal: " $5 "\033[0m";
    }
}'

echo ""

# Check memory usage
print_info "Checking memory usage..."
free -h | grep Mem | awk '{
    total = $2;
    used = $3;
    free = $4;
    printf "Total: %s, Used: %s, Free: %s\n", total, used, free;
}'

echo ""

# Check load average
print_info "System load average:"
uptime | awk -F'load average:' '{print $2}'

echo ""

# Summary
print_success "Health check completed!"
