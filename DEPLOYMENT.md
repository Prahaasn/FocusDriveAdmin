# FocusDrive Backend Deployment Guide

## Production Deployment Options

### Option 1: AWS (Recommended)

**Services:**
- EC2 for backend server
- RDS PostgreSQL for database
- ElastiCache Redis for caching
- Application Load Balancer
- CloudWatch for monitoring
- Route53 for DNS

**Cost Estimate (monthly):**
- EC2 t3.medium: ~$30
- RDS db.t3.small: ~$25
- ElastiCache t3.micro: ~$15
- Load Balancer: ~$20
- **Total: ~$90/month**

**Setup:**
```bash
# 1. Launch EC2 instance (Ubuntu 22.04)
# 2. Install Node.js
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt-get install -y nodejs

# 3. Install PostgreSQL client
sudo apt-get install postgresql-client

# 4. Clone and setup
git clone https://github.com/yourusername/focusdrive-backend.git
cd focusdrive-backend
npm install
npm run build

# 5. Setup environment
cp .env.example .env
# Edit .env with production values

# 6. Install PM2 for process management
sudo npm install -g pm2
pm2 start dist/server.js --name focusdrive-api
pm2 startup
pm2 save

# 7. Setup nginx reverse proxy
sudo apt-get install nginx
```

**Nginx config:**
```nginx
server {
    listen 80;
    server_name api.focusdrive.com;

    location / {
        proxy_pass http://localhost:5000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
    }

    location /socket.io/ {
        proxy_pass http://localhost:5000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
    }
}
```

**Setup SSL with Let's Encrypt:**
```bash
sudo apt-get install certbot python3-certbot-nginx
sudo certbot --nginx -d api.focusdrive.com
```

### Option 2: Render.com (Easiest)

**Cost:** ~$7-25/month

**Setup:**
1. Connect GitHub repo
2. Add environment variables
3. Deploy automatically

**render.yaml:**
```yaml
services:
  - type: web
    name: focusdrive-api
    env: node
    buildCommand: npm install && npm run build
    startCommand: npm start
    envVars:
      - key: NODE_ENV
        value: production
      - key: DATABASE_URL
        fromDatabase:
          name: focusdrive-db
          property: connectionString

databases:
  - name: focusdrive-db
    databaseName: focusdrive
    plan: starter
```

### Option 3: Railway.app

**Cost:** ~$5-20/month

Similar to Render, automatic deployment from GitHub.

## Database Setup

### PostgreSQL on AWS RDS

```bash
# Connect to RDS
psql -h your-rds-endpoint.amazonaws.com -U postgres -d focusdrive

# Run migrations
npm run migrate

# Create admin user
npm run createAdmin
```

### Backup Strategy

**Automated Daily Backups:**
```bash
# Add to crontab
0 2 * * * pg_dump -h your-db-host -U postgres focusdrive | gzip > /backups/focusdrive-$(date +\%Y\%m\%d).sql.gz
```

**AWS RDS Automated Backups:**
- Enable automated backups (default: 7 days retention)
- Create manual snapshots before major updates

## Monitoring & Alerts

### CloudWatch Alarms

Monitor:
- CPU utilization > 80%
- Memory utilization > 80%
- Database connections > 80% of max
- Error rate > 5%
- Response time > 1000ms

### Application Monitoring

**Add Sentry for error tracking:**
```bash
npm install @sentry/node
```

```typescript
import * as Sentry from '@sentry/node';

Sentry.init({
  dsn: process.env.SENTRY_DSN,
  environment: process.env.NODE_ENV,
});
```

## Scaling Strategy

### Vertical Scaling (First)
- Upgrade EC2 instance type
- Increase RDS instance size
- Add ElastiCache for Redis

### Horizontal Scaling (Later)
When you hit 10,000+ devices:

1. **Load Balancer + Multiple Instances**
   ```
   ALB → [EC2 Instance 1]
      → [EC2 Instance 2]
      → [EC2 Instance 3]
   ```

2. **Database Read Replicas**
   - Master for writes
   - Read replicas for queries
   - Route read traffic to replicas

3. **Redis Cluster**
   - Cache frequent queries
   - Store real-time data
   - Session management

### Cost Projections

| Devices | Infrastructure | Monthly Cost |
|---------|---------------|--------------|
| 0-1,000 | Single server | ~$90 |
| 1K-10K | 2x servers + caching | ~$250 |
| 10K-100K | Load balanced + replicas | ~$800 |
| 100K+ | Multi-region + CDN | $2,500+ |

## Security Hardening

### Environment Variables
Never commit `.env` - use AWS Secrets Manager:
```bash
aws secretsmanager create-secret \
  --name focusdrive/production \
  --secret-string file://secrets.json
```

### Firewall Rules
```bash
# Only allow 80, 443, and SSH
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw allow 22/tcp
sudo ufw enable
```

### Database Security
- Enable SSL connections
- Restrict to VPC only
- Use strong passwords
- Rotate credentials regularly

### API Security
- Enable rate limiting
- Implement API keys for devices
- Use JWT with short expiration
- Regular security audits

## Monitoring Dashboard

### PM2 Monitoring
```bash
pm2 monit
```

### Custom Metrics
```typescript
// Track critical metrics
app.get('/metrics', (req, res) => {
  res.json({
    uptime: process.uptime(),
    memory: process.memoryUsage(),
    activeConnections: io.engine.clientsCount,
    timestamp: new Date()
  });
});
```

## Disaster Recovery

### Backup Schedule
- Database: Daily automated + weekly manual
- Code: GitHub (always backed up)
- Logs: CloudWatch 30-day retention

### Recovery Procedure
1. Launch new EC2 from AMI
2. Restore database from snapshot
3. Deploy latest code
4. Update DNS records
5. Verify functionality

**RTO (Recovery Time Objective):** < 1 hour
**RPO (Recovery Point Objective):** < 24 hours

## CI/CD Pipeline

### GitHub Actions
```yaml
name: Deploy to Production

on:
  push:
    branches: [ main ]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2

      - name: Setup Node.js
        uses: actions/setup-node@v2
        with:
          node-version: '20'

      - name: Install dependencies
        run: npm ci

      - name: Run tests
        run: npm test

      - name: Build
        run: npm run build

      - name: Deploy to server
        run: |
          # Your deployment script
          ssh user@server 'cd /app && git pull && npm install && pm2 restart all'
```

## Performance Optimization

### Database
- Add indexes on frequently queried columns
- Use connection pooling (already configured)
- Monitor slow queries
- Vacuum regularly

### API
- Implement Redis caching
- Use CDN for static assets
- Enable gzip compression
- Optimize JSON payloads

### WebSocket
- Use sticky sessions with load balancer
- Implement connection pooling
- Rate limit socket events

## Compliance & Legal

### GDPR Compliance
- Implement data deletion endpoint
- Add consent tracking
- Enable data export
- Audit logging

### Data Retention
- Events: 90 days
- Sessions: 1 year
- User data: Until deletion request
- Logs: 30 days

## Support & Maintenance

### Weekly Tasks
- Review error logs
- Check system metrics
- Verify backups
- Update dependencies

### Monthly Tasks
- Security patches
- Performance review
- Capacity planning
- Cost optimization

### Quarterly Tasks
- Major updates
- Security audit
- DR drill
- Architecture review
