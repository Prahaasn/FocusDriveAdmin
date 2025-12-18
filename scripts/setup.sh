#!/bin/bash

# FocusDrive Server Setup Script
# Run this on a fresh Ubuntu 22.04 server

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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

print_header() {
    echo -e "${BLUE}======================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}======================================${NC}"
}

# Check if running as root
if [ "$EUID" -eq 0 ]; then
    print_error "Please do not run this script as root"
    exit 1
fi

print_header "FocusDrive Server Setup"
echo ""

# Update system
print_info "Updating system packages..."
sudo apt-get update
sudo apt-get upgrade -y
print_success "System updated"

# Install Node.js 20
print_info "Installing Node.js 20..."
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt-get install -y nodejs
print_success "Node.js installed: $(node --version)"

# Install PostgreSQL 15
print_info "Installing PostgreSQL 15..."
sudo apt-get install -y postgresql postgresql-contrib
print_success "PostgreSQL installed"

# Install Redis
print_info "Installing Redis..."
sudo apt-get install -y redis-server
print_success "Redis installed"

# Install Nginx
print_info "Installing Nginx..."
sudo apt-get install -y nginx
print_success "Nginx installed"

# Install PM2
print_info "Installing PM2..."
sudo npm install -g pm2
print_success "PM2 installed"

# Install other useful tools
print_info "Installing additional tools..."
sudo apt-get install -y git curl wget htop jq bc
print_success "Additional tools installed"

# Configure PostgreSQL
print_info "Configuring PostgreSQL..."
read -p "Enter database name [focusdrive]: " DB_NAME
DB_NAME=${DB_NAME:-focusdrive}

read -p "Enter database user [focusdrive_user]: " DB_USER
DB_USER=${DB_USER:-focusdrive_user}

read -sp "Enter database password: " DB_PASSWORD
echo ""

sudo -u postgres psql <<EOF
CREATE DATABASE $DB_NAME;
CREATE USER $DB_USER WITH PASSWORD '$DB_PASSWORD';
GRANT ALL PRIVILEGES ON DATABASE $DB_NAME TO $DB_USER;
\q
EOF

print_success "PostgreSQL configured"

# Configure Redis
print_info "Configuring Redis..."
sudo sed -i 's/supervised no/supervised systemd/g' /etc/redis/redis.conf
sudo systemctl restart redis-server
sudo systemctl enable redis-server
print_success "Redis configured"

# Configure firewall
print_info "Configuring firewall..."
sudo ufw allow OpenSSH
sudo ufw allow 'Nginx Full'
sudo ufw --force enable
print_success "Firewall configured"

# Create application directory
print_info "Creating application directory..."
APP_DIR="/home/$(whoami)/FocusDriveAdmin"
mkdir -p "$APP_DIR"
mkdir -p "$APP_DIR/logs"
mkdir -p "/home/$(whoami)/backups/focusdrive"
print_success "Directories created"

# Clone repository
print_info "Ready to clone repository"
read -p "Enter your GitHub repository URL: " REPO_URL
git clone "$REPO_URL" "$APP_DIR" || print_error "Failed to clone repository"

# Install application dependencies
if [ -f "$APP_DIR/package.json" ]; then
    print_info "Installing application dependencies..."
    cd "$APP_DIR"
    npm install
    print_success "Dependencies installed"
fi

# Setup environment file
print_info "Creating environment file..."
if [ -f "$APP_DIR/.env.example" ]; then
    cp "$APP_DIR/.env.example" "$APP_DIR/.env"

    # Update .env with database credentials
    sed -i "s|DATABASE_URL=.*|DATABASE_URL=postgresql://$DB_USER:$DB_PASSWORD@localhost:5432/$DB_NAME|g" "$APP_DIR/.env"
    sed -i "s|REDIS_URL=.*|REDIS_URL=redis://localhost:6379|g" "$APP_DIR/.env"

    # Generate JWT secret
    JWT_SECRET=$(openssl rand -base64 32)
    sed -i "s|JWT_SECRET=.*|JWT_SECRET=$JWT_SECRET|g" "$APP_DIR/.env"

    print_success "Environment file created"
    print_info "Please edit $APP_DIR/.env to add any additional configuration"
else
    print_info "No .env.example found, you'll need to create .env manually"
fi

# Make scripts executable
print_info "Making scripts executable..."
chmod +x "$APP_DIR/scripts/"*.sh
print_success "Scripts are executable"

# Setup backup cron job
print_info "Setting up backup cron job..."
(crontab -l 2>/dev/null; echo "0 2 * * * $APP_DIR/scripts/backup.sh") | crontab -
print_success "Backup cron job added (runs daily at 2 AM)"

# Setup PM2 startup
print_info "Configuring PM2 startup..."
pm2 startup | tail -n 1 | sudo bash
print_success "PM2 startup configured"

echo ""
print_header "Setup Complete!"
echo ""
print_info "Next steps:"
echo "1. Edit the environment file: nano $APP_DIR/.env"
echo "2. Build the application: cd $APP_DIR && npm run build"
echo "3. Start the application: pm2 start $APP_DIR/deployment/pm2.config.js"
echo "4. Save PM2 configuration: pm2 save"
echo "5. Configure Nginx: sudo cp $APP_DIR/deployment/nginx.conf /etc/nginx/sites-available/focusdrive"
echo "6. Enable Nginx site: sudo ln -s /etc/nginx/sites-available/focusdrive /etc/nginx/sites-enabled/"
echo "7. Test Nginx config: sudo nginx -t"
echo "8. Restart Nginx: sudo systemctl restart nginx"
echo "9. Setup SSL: sudo certbot --nginx -d your-domain.com"
echo ""
print_success "Your server is ready for deployment!"
