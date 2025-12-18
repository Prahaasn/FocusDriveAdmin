# FocusDriveAdmin

Backend infrastructure and deployment documentation for FocusDrive.

## Quick Links

- **[Quick Start Guide](docs/QUICKSTART.md)** - Deploy in 15-30 minutes
- **[Full Deployment Guide](docs/DEPLOYMENT.md)** - Comprehensive deployment options
- **[Security Guide](docs/SECURITY.md)** - Security hardening and best practices
- **[Monitoring Guide](docs/MONITORING.md)** - Monitoring, alerts, and logging

## Repository Structure

```
FocusDriveAdmin/
├── docs/                    # Documentation
│   ├── DEPLOYMENT.md       # Full deployment guide
│   ├── QUICKSTART.md       # Quick start guide
│   ├── SECURITY.md         # Security hardening
│   └── MONITORING.md       # Monitoring & alerts
├── deployment/             # Deployment configurations
│   ├── nginx.conf          # Nginx reverse proxy config
│   ├── render.yaml         # Render.com configuration
│   └── pm2.config.js       # PM2 process manager config
├── scripts/                # Utility scripts
│   ├── backup.sh           # Database backup script
│   ├── deploy.sh           # Deployment automation
│   ├── health-check.sh     # Health check utility
│   └── setup.sh            # Initial server setup
├── .github/workflows/      # CI/CD pipelines
│   ├── deploy.yml          # Production deployment
│   └── pr-check.yml        # PR checks
└── .env.example            # Environment variables template
```

## Getting Started

### Option 1: Quick Deploy to Render.com (Easiest)

1. Fork this repository
2. Create a [Render.com](https://render.com) account
3. Connect your GitHub repository
4. Deploy using the included `render.yaml`
5. Your API will be live in ~5 minutes

See [Quick Start Guide](docs/QUICKSTART.md) for detailed steps.

### Option 2: Deploy to AWS

1. Launch an EC2 instance (Ubuntu 22.04)
2. Run the setup script:
   ```bash
   bash <(curl -s https://raw.githubusercontent.com/yourusername/FocusDriveAdmin/main/scripts/setup.sh)
   ```
3. Follow the prompts to configure your server

See [Full Deployment Guide](docs/DEPLOYMENT.md) for detailed steps.

## Features

### Deployment Options

- **Render.com** - Easiest, automated deployment (~$7-25/month)
- **AWS** - Full control, scalable (~$90/month)
- **Railway** - Alternative platform (~$5-20/month)

### Included Configurations

- **Nginx** - Reverse proxy with SSL/TLS
- **PM2** - Process management and monitoring
- **GitHub Actions** - Automated CI/CD
- **Database** - PostgreSQL with automated backups
- **Caching** - Redis configuration
- **Monitoring** - Health checks and metrics

### Security Features

- SSL/TLS encryption
- Firewall configuration
- Rate limiting
- CORS protection
- Security headers
- API key authentication
- JWT tokens

### Monitoring & Alerts

- Health check endpoints
- Metrics collection
- CloudWatch integration
- Sentry error tracking
- Uptime monitoring
- Slack/Email alerts

## Prerequisites

- **Node.js** 20.x or higher
- **PostgreSQL** 15.x or higher
- **Redis** 7.x or higher (optional)
- **Domain name** (optional, for SSL)

## Environment Variables

Copy `.env.example` to `.env` and configure:

```bash
cp .env.example .env
```

**Required variables:**

- `DATABASE_URL` - PostgreSQL connection string
- `JWT_SECRET` - Secret for JWT tokens
- `NODE_ENV` - Environment (production/development)

**Optional variables:**

- `REDIS_URL` - Redis connection string
- `SENTRY_DSN` - Sentry error tracking
- `SLACK_WEBHOOK_URL` - Slack notifications

See `.env.example` for all available variables.

## Quick Commands

### Development

```bash
npm install          # Install dependencies
npm run dev          # Start development server
npm test            # Run tests
npm run lint        # Run linter
```

### Production

```bash
npm run build       # Build for production
npm start           # Start production server
pm2 start deployment/pm2.config.js  # Start with PM2
```

### Maintenance

```bash
./scripts/backup.sh         # Backup database
./scripts/deploy.sh         # Deploy to production
./scripts/health-check.sh   # Check system health
```

## Deployment Costs

| Option | Monthly Cost | Best For |
|--------|-------------|----------|
| Render.com Starter | $7-25 | Testing, small apps |
| AWS Basic | ~$90 | Production ready |
| AWS Scaled | $250-800 | 10K+ devices |

## Scaling

### Current Capacity
- Single server: 0-1,000 devices
- Cost: ~$90/month

### When to Scale

**1,000-10,000 devices:**
- Add load balancer
- 2-3 server instances
- Redis caching
- Cost: ~$250/month

**10,000+ devices:**
- Multi-region deployment
- Database read replicas
- CDN integration
- Cost: $800+/month

See [Deployment Guide](docs/DEPLOYMENT.md) for detailed scaling strategy.

## Support & Maintenance

### Weekly Tasks
- Review error logs
- Check system metrics
- Verify backups

### Monthly Tasks
- Security patches
- Performance review
- Update dependencies

### Quarterly Tasks
- Security audit
- Architecture review
- Disaster recovery drill

## Security

### Security Checklist

- [ ] SSL/TLS certificates installed
- [ ] Firewall configured
- [ ] Database encrypted
- [ ] Environment variables secured
- [ ] Rate limiting enabled
- [ ] Security headers configured
- [ ] Regular backups scheduled

See [Security Guide](docs/SECURITY.md) for complete hardening steps.

## Monitoring

### What We Monitor

- **System**: CPU, memory, disk usage
- **Application**: Requests, errors, response time
- **Database**: Connections, query performance
- **Business**: Active devices, sessions, events

### Alert Channels

- Email notifications
- Slack integration
- PagerDuty (optional)
- SMS alerts (optional)

See [Monitoring Guide](docs/MONITORING.md) for setup instructions.

## CI/CD Pipeline

### GitHub Actions

Automated workflows for:
- **Pull Requests** - Linting, testing, type checking
- **Main Branch** - Build, test, deploy to production
- **Security** - Dependency scanning, vulnerability checks

Configure these secrets in GitHub:
- `SSH_PRIVATE_KEY` - SSH key for deployment
- `SERVER_HOST` - Production server hostname
- `SERVER_USER` - SSH username
- `SLACK_WEBHOOK` - Slack notifications (optional)

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and linting
5. Submit a pull request

## License

This project is licensed under the MIT License.

## Support

For issues or questions:
- Check the [documentation](docs/)
- Review [configuration examples](deployment/)
- Open an issue on GitHub

## Additional Resources

- [Node.js Best Practices](https://github.com/goldbergyoni/nodebestpractices)
- [PostgreSQL Documentation](https://www.postgresql.org/docs/)
- [Nginx Documentation](https://nginx.org/en/docs/)
- [PM2 Documentation](https://pm2.keymetrics.io/docs/)
- [AWS Documentation](https://docs.aws.amazon.com/)

---

**Made with ❤️ for FocusDrive**