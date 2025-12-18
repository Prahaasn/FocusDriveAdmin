# Quick Start Deployment Guide

This guide will help you deploy FocusDrive backend to production in under 30 minutes.

## Prerequisites

- [ ] GitHub account
- [ ] Domain name (optional for testing)
- [ ] Credit card for hosting provider

## Option 1: Deploy to Render.com (Fastest)

**Time: ~15 minutes**

### Step 1: Prepare Repository

1. Ensure `render.yaml` is in your repository root (already included)
2. Ensure `.env.example` exists (already included)

### Step 2: Create Render Account

1. Go to [render.com](https://render.com)
2. Sign up with GitHub
3. Authorize Render to access your repository

### Step 3: Create New Web Service

1. Click "New +" → "Blueprint"
2. Connect your repository
3. Render will detect `render.yaml` automatically
4. Review the services:
   - Web service (API)
   - PostgreSQL database
   - Redis instance

### Step 4: Configure Environment Variables

Render will prompt for these variables:
```
JWT_SECRET=<generate random string>
NODE_ENV=production
ALLOWED_ORIGINS=https://your-frontend-domain.com
```

Generate JWT secret:
```bash
openssl rand -base64 32
```

### Step 5: Deploy

1. Click "Apply"
2. Wait for deployment (~5 minutes)
3. Your API will be live at: `https://your-service-name.onrender.com`

### Step 6: Test Deployment

```bash
curl https://your-service-name.onrender.com/health
```

You should see:
```json
{
  "status": "healthy",
  "timestamp": "2025-12-18T00:00:00.000Z",
  "checks": {
    "database": true,
    "redis": true,
    "disk": true
  }
}
```

## Option 2: Deploy to AWS (More Control)

**Time: ~30 minutes**

### Step 1: Launch EC2 Instance

1. Go to AWS Console → EC2
2. Launch Instance:
   - AMI: Ubuntu 22.04 LTS
   - Instance type: t3.medium
   - Storage: 20GB
   - Security group: Allow ports 22, 80, 443

### Step 2: Connect and Setup

```bash
# Connect via SSH
ssh -i your-key.pem ubuntu@your-instance-ip

# Update system
sudo apt-get update && sudo apt-get upgrade -y

# Install Node.js 20
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt-get install -y nodejs

# Install PostgreSQL
sudo apt-get install -y postgresql postgresql-contrib

# Install Redis
sudo apt-get install -y redis-server

# Install Nginx
sudo apt-get install -y nginx

# Install PM2
sudo npm install -g pm2
```

### Step 3: Setup Database

```bash
# Create database
sudo -u postgres createdb focusdrive

# Create user
sudo -u postgres createuser focusdrive_user

# Set password
sudo -u postgres psql
```

In PostgreSQL:
```sql
ALTER USER focusdrive_user WITH PASSWORD 'your_secure_password';
GRANT ALL PRIVILEGES ON DATABASE focusdrive TO focusdrive_user;
\q
```

### Step 4: Clone and Setup Application

```bash
# Clone repository
cd /home/ubuntu
git clone https://github.com/yourusername/FocusDriveAdmin.git
cd FocusDriveAdmin

# Install dependencies
npm install

# Setup environment
cp .env.example .env
nano .env
```

Edit `.env`:
```
DATABASE_URL=postgresql://focusdrive_user:your_secure_password@localhost:5432/focusdrive
REDIS_URL=redis://localhost:6379
JWT_SECRET=<your_generated_secret>
NODE_ENV=production
PORT=5000
```

### Step 5: Build and Start

```bash
# Build application
npm run build

# Start with PM2
pm2 start dist/server.js --name focusdrive-api

# Setup auto-start
pm2 startup
pm2 save
```

### Step 6: Configure Nginx

```bash
# Copy nginx config
sudo cp deployment/nginx.conf /etc/nginx/sites-available/focusdrive

# Enable site
sudo ln -s /etc/nginx/sites-available/focusdrive /etc/nginx/sites-enabled/

# Remove default
sudo rm /etc/nginx/sites-enabled/default

# Test configuration
sudo nginx -t

# Restart nginx
sudo systemctl restart nginx
```

### Step 7: Setup SSL

```bash
# Install certbot
sudo apt-get install -y certbot python3-certbot-nginx

# Get certificate
sudo certbot --nginx -d api.focusdrive.com
```

### Step 8: Test Deployment

```bash
curl https://api.focusdrive.com/health
```

## Post-Deployment Tasks

### 1. Setup Monitoring

**Install monitoring tools:**
```bash
# Create Sentry account
# Get DSN from sentry.io
# Add to .env:
echo "SENTRY_DSN=your_sentry_dsn" >> .env

# Restart application
pm2 restart focusdrive-api
```

### 2. Setup Backups

```bash
# Make backup script executable
chmod +x scripts/backup.sh

# Add to crontab
crontab -e

# Add this line for daily backups at 2 AM:
0 2 * * * /home/ubuntu/FocusDriveAdmin/scripts/backup.sh
```

### 3. Setup Uptime Monitoring

1. Create account at [uptimerobot.com](https://uptimerobot.com)
2. Add monitor:
   - Type: HTTP(s)
   - URL: Your health check endpoint
   - Interval: 5 minutes
3. Add alert email

### 4. Configure Alerts

**Slack webhook (optional):**
```bash
# Add to .env
echo "SLACK_WEBHOOK_URL=your_webhook_url" >> .env
pm2 restart focusdrive-api
```

## Verification Checklist

After deployment, verify:

- [ ] Health check endpoint responds with 200
- [ ] Database connection works
- [ ] Redis connection works
- [ ] API endpoints respond correctly
- [ ] WebSocket connections work
- [ ] SSL certificate is valid
- [ ] Monitoring is active
- [ ] Backups are scheduled
- [ ] Logs are being written
- [ ] PM2 process is running

## Testing Endpoints

```bash
# Health check
curl https://your-domain.com/health

# Metrics (if implemented)
curl https://your-domain.com/metrics

# Test API endpoint
curl https://your-domain.com/api/devices

# Test WebSocket
# Use browser console or wscat:
npm install -g wscat
wscat -c wss://your-domain.com
```

## Common Issues

### Database Connection Failed

Check:
```bash
# Verify PostgreSQL is running
sudo systemctl status postgresql

# Check connection
psql -h localhost -U focusdrive_user -d focusdrive

# Check .env DATABASE_URL
cat .env | grep DATABASE_URL
```

### Port Already in Use

```bash
# Find process using port 5000
sudo lsof -i :5000

# Kill process
sudo kill -9 <PID>

# Restart application
pm2 restart focusdrive-api
```

### Nginx 502 Bad Gateway

```bash
# Check if app is running
pm2 list

# Check app logs
pm2 logs focusdrive-api

# Check nginx error log
sudo tail -f /var/log/nginx/error.log
```

### SSL Certificate Issues

```bash
# Test certificate renewal
sudo certbot renew --dry-run

# Force renewal
sudo certbot renew --force-renewal
```

## Next Steps

1. Review [Security Guide](./SECURITY.md) for hardening
2. Setup [Monitoring](./MONITORING.md) dashboards
3. Configure CI/CD pipeline (see `.github/workflows/deploy.yml`)
4. Review [Full Deployment Guide](./DEPLOYMENT.md) for scaling

## Getting Help

- Documentation: `/docs` directory
- Configuration examples: `/deployment` directory
- Scripts: `/scripts` directory
- GitHub Issues: Create issue in repository

## Estimated Costs

**Render.com:**
- Starter: $7/month (1 service)
- Standard: $25/month (production ready)

**AWS:**
- Development: ~$30/month
- Production: ~$90/month
- Scale: $250-800/month

**Domain & SSL:**
- Domain: $10-15/year
- SSL: Free (Let's Encrypt)

Choose based on your needs:
- **Just testing?** Use Render.com free tier
- **Small production?** Render.com $25/month
- **Need control?** AWS $90/month
- **Scaling?** AWS with load balancer
