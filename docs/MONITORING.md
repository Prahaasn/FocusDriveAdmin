# Monitoring & Alerts Guide

## Application Monitoring

### Sentry Integration

**Install Sentry:**
```bash
npm install @sentry/node @sentry/profiling-node
```

**Configure Sentry:**
```typescript
import * as Sentry from '@sentry/node';
import { ProfilingIntegration } from '@sentry/profiling-node';

Sentry.init({
  dsn: process.env.SENTRY_DSN,
  environment: process.env.NODE_ENV,
  integrations: [
    new ProfilingIntegration(),
  ],
  tracesSampleRate: 1.0,
  profilesSampleRate: 1.0,
});

// Error handling middleware
app.use(Sentry.Handlers.errorHandler());
```

**Track custom events:**
```typescript
// Track performance
Sentry.startTransaction({
  name: 'Device Sync',
  op: 'sync'
});

// Capture custom errors
try {
  await syncDevices();
} catch (error) {
  Sentry.captureException(error, {
    tags: {
      operation: 'device-sync'
    }
  });
}
```

## CloudWatch Monitoring

### Custom Metrics

```typescript
import { CloudWatchClient, PutMetricDataCommand } from '@aws-sdk/client-cloudwatch';

const cloudwatch = new CloudWatchClient({ region: 'us-east-1' });

async function sendMetric(name: string, value: number) {
  await cloudwatch.send(new PutMetricDataCommand({
    Namespace: 'FocusDrive',
    MetricData: [
      {
        MetricName: name,
        Value: value,
        Unit: 'Count',
        Timestamp: new Date()
      }
    ]
  }));
}

// Track metrics
sendMetric('ActiveDevices', activeDeviceCount);
sendMetric('ApiRequests', requestCount);
sendMetric('ErrorRate', errorRate);
```

### CloudWatch Alarms

**CPU Utilization:**
```bash
aws cloudwatch put-metric-alarm \
  --alarm-name focusdrive-high-cpu \
  --alarm-description "Alert when CPU exceeds 80%" \
  --metric-name CPUUtilization \
  --namespace AWS/EC2 \
  --statistic Average \
  --period 300 \
  --threshold 80 \
  --comparison-operator GreaterThanThreshold \
  --evaluation-periods 2
```

**Memory Utilization:**
```bash
aws cloudwatch put-metric-alarm \
  --alarm-name focusdrive-high-memory \
  --alarm-description "Alert when memory exceeds 80%" \
  --metric-name MemoryUtilization \
  --namespace System/Linux \
  --statistic Average \
  --period 300 \
  --threshold 80 \
  --comparison-operator GreaterThanThreshold \
  --evaluation-periods 2
```

**Database Connections:**
```bash
aws cloudwatch put-metric-alarm \
  --alarm-name focusdrive-db-connections \
  --alarm-description "Alert when DB connections exceed 80% of max" \
  --metric-name DatabaseConnections \
  --namespace AWS/RDS \
  --statistic Average \
  --period 300 \
  --threshold 80 \
  --comparison-operator GreaterThanThreshold \
  --evaluation-periods 2
```

**Error Rate:**
```bash
aws cloudwatch put-metric-alarm \
  --alarm-name focusdrive-error-rate \
  --alarm-description "Alert when error rate exceeds 5%" \
  --metric-name ErrorRate \
  --namespace FocusDrive \
  --statistic Average \
  --period 300 \
  --threshold 5 \
  --comparison-operator GreaterThanThreshold \
  --evaluation-periods 1
```

**Response Time:**
```bash
aws cloudwatch put-metric-alarm \
  --alarm-name focusdrive-slow-response \
  --alarm-description "Alert when response time exceeds 1000ms" \
  --metric-name ResponseTime \
  --namespace FocusDrive \
  --statistic Average \
  --period 300 \
  --threshold 1000 \
  --comparison-operator GreaterThanThreshold \
  --evaluation-periods 2
```

## PM2 Monitoring

### Basic Monitoring

```bash
# View all processes
pm2 list

# Monitor in real-time
pm2 monit

# View logs
pm2 logs

# View logs for specific app
pm2 logs focusdrive-api

# View error logs only
pm2 logs --err
```

### PM2 Plus (Advanced Monitoring)

```bash
# Link to PM2 Plus
pm2 link <secret> <public>

# Enable monitoring
pm2 install pm2-server-monit
```

**Features:**
- Real-time metrics
- Custom metrics
- Exception tracking
- Logs management
- Notifications

### Custom Metrics Endpoint

```typescript
import os from 'os';
import { performance } from 'perf_hooks';

app.get('/metrics', (req, res) => {
  const metrics = {
    // System metrics
    uptime: process.uptime(),
    nodeVersion: process.version,
    platform: os.platform(),

    // Memory metrics
    memory: {
      used: process.memoryUsage(),
      total: os.totalmem(),
      free: os.freemem(),
      usagePercent: ((os.totalmem() - os.freemem()) / os.totalmem() * 100).toFixed(2)
    },

    // CPU metrics
    cpu: {
      usage: process.cpuUsage(),
      loadAvg: os.loadavg(),
      cores: os.cpus().length
    },

    // Application metrics
    app: {
      activeConnections: io.engine.clientsCount,
      requestCount: globalRequestCount,
      errorCount: globalErrorCount,
      dbConnectionPoolSize: pool.totalCount,
      dbIdleConnections: pool.idleCount,
      dbWaitingClients: pool.waitingCount
    },

    timestamp: new Date()
  };

  res.json(metrics);
});
```

## Health Check Endpoint

```typescript
app.get('/health', async (req, res) => {
  const health = {
    status: 'healthy',
    timestamp: new Date(),
    checks: {
      database: false,
      redis: false,
      disk: false
    }
  };

  try {
    // Check database
    await pool.query('SELECT 1');
    health.checks.database = true;
  } catch (error) {
    health.status = 'unhealthy';
    Sentry.captureException(error);
  }

  try {
    // Check Redis
    await redis.ping();
    health.checks.redis = true;
  } catch (error) {
    health.status = 'unhealthy';
    Sentry.captureException(error);
  }

  // Check disk space
  const diskSpace = await checkDiskSpace('/');
  health.checks.disk = diskSpace.free > 1000000000; // 1GB minimum

  const statusCode = health.status === 'healthy' ? 200 : 503;
  res.status(statusCode).json(health);
});
```

## Logging Strategy

### Winston Logger Configuration

```typescript
import winston from 'winston';
import DailyRotateFile from 'winston-daily-rotate-file';

const logger = winston.createLogger({
  level: process.env.LOG_LEVEL || 'info',
  format: winston.format.combine(
    winston.format.timestamp(),
    winston.format.errors({ stack: true }),
    winston.format.json()
  ),
  defaultMeta: { service: 'focusdrive-api' },
  transports: [
    // Error logs
    new DailyRotateFile({
      filename: 'logs/error-%DATE%.log',
      datePattern: 'YYYY-MM-DD',
      level: 'error',
      maxFiles: '30d',
      maxSize: '20m'
    }),

    // Combined logs
    new DailyRotateFile({
      filename: 'logs/combined-%DATE%.log',
      datePattern: 'YYYY-MM-DD',
      maxFiles: '30d',
      maxSize: '20m'
    }),

    // Console for development
    new winston.transports.Console({
      format: winston.format.combine(
        winston.format.colorize(),
        winston.format.simple()
      )
    })
  ]
});

export default logger;
```

### Log Usage

```typescript
import logger from './logger';

// Info logs
logger.info('User logged in', { userId: user.id, ip: req.ip });

// Warning logs
logger.warn('Rate limit exceeded', { ip: req.ip, endpoint: req.path });

// Error logs
logger.error('Database connection failed', { error: error.message, stack: error.stack });

// Debug logs
logger.debug('Processing request', { method: req.method, path: req.path });
```

## Database Monitoring

### Query Performance Monitoring

```typescript
import { performance } from 'perf_hooks';

async function monitoredQuery(query: string, params: any[]) {
  const start = performance.now();

  try {
    const result = await pool.query(query, params);
    const duration = performance.now() - start;

    // Log slow queries
    if (duration > 1000) {
      logger.warn('Slow query detected', {
        query,
        duration: `${duration}ms`,
        params
      });
    }

    return result;
  } catch (error) {
    logger.error('Query failed', { query, params, error });
    throw error;
  }
}
```

### PostgreSQL Monitoring Queries

```sql
-- Active connections
SELECT count(*) FROM pg_stat_activity;

-- Long running queries
SELECT pid, now() - pg_stat_activity.query_start AS duration, query
FROM pg_stat_activity
WHERE (now() - pg_stat_activity.query_start) > interval '5 minutes';

-- Database size
SELECT pg_size_pretty(pg_database_size('focusdrive'));

-- Table sizes
SELECT
  schemaname,
  tablename,
  pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS size
FROM pg_tables
WHERE schemaname = 'public'
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;

-- Index usage
SELECT
  schemaname,
  tablename,
  indexname,
  idx_scan,
  idx_tup_read,
  idx_tup_fetch
FROM pg_stat_user_indexes
ORDER BY idx_scan ASC;
```

## Uptime Monitoring

### UptimeRobot Configuration

**Free tier includes:**
- 50 monitors
- 5-minute check interval
- Email/SMS alerts

**Setup:**
1. Create account at uptimerobot.com
2. Add monitor:
   - Type: HTTP(s)
   - URL: https://api.focusdrive.com/health
   - Interval: 5 minutes
3. Add alert contacts

### Pingdom

Alternative with more features:
- 1-minute check interval
- Transaction monitoring
- Real user monitoring
- Page speed monitoring

## Alert Channels

### Email Alerts

Configure SNS topic for email alerts:
```bash
aws sns create-topic --name focusdrive-alerts

aws sns subscribe \
  --topic-arn arn:aws:sns:us-east-1:123456789:focusdrive-alerts \
  --protocol email \
  --notification-endpoint your-email@example.com
```

### Slack Alerts

**Create webhook:**
1. Go to Slack App settings
2. Create incoming webhook
3. Use webhook URL in alerting

```typescript
async function sendSlackAlert(message: string) {
  await fetch(process.env.SLACK_WEBHOOK_URL, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      text: message,
      username: 'FocusDrive Monitor',
      icon_emoji: ':warning:'
    })
  });
}

// Usage
sendSlackAlert('🚨 High CPU usage detected: 85%');
```

### PagerDuty Integration

For critical alerts and on-call rotation:
```typescript
import { PagerDutyClient } from '@pagerduty/pdjs';

const pd = new PagerDutyClient({
  token: process.env.PAGERDUTY_TOKEN
});

async function triggerIncident(severity: string, message: string) {
  await pd.incidents.createIncident({
    incident: {
      type: 'incident',
      title: message,
      service: {
        id: process.env.PAGERDUTY_SERVICE_ID,
        type: 'service_reference'
      },
      urgency: severity === 'critical' ? 'high' : 'low'
    }
  });
}
```

## Monitoring Dashboard

### Grafana Setup

**Install Grafana:**
```bash
sudo apt-get install -y software-properties-common
sudo add-apt-repository "deb https://packages.grafana.com/oss/deb stable main"
sudo apt-get update
sudo apt-get install grafana

sudo systemctl start grafana-server
sudo systemctl enable grafana-server
```

**Configure data sources:**
- CloudWatch
- PostgreSQL
- Prometheus (if using)

**Create dashboards for:**
- System metrics (CPU, Memory, Disk)
- Application metrics (Requests, Errors, Response time)
- Database metrics (Connections, Query performance)
- Business metrics (Active devices, Sessions, Events)

## Key Metrics to Monitor

### System Metrics
- CPU utilization
- Memory usage
- Disk space
- Network I/O
- Load average

### Application Metrics
- Request rate
- Error rate
- Response time (p50, p95, p99)
- Active connections
- WebSocket connections

### Database Metrics
- Connection pool usage
- Query performance
- Slow queries
- Database size
- Replication lag (if using replicas)

### Business Metrics
- Active devices
- Daily active users
- Events processed
- Session duration
- Error types and frequency

## Monitoring Checklist

- [ ] Sentry configured for error tracking
- [ ] CloudWatch alarms set up
- [ ] PM2 monitoring enabled
- [ ] Health check endpoint implemented
- [ ] Metrics endpoint created
- [ ] Logging configured with rotation
- [ ] Database monitoring queries scheduled
- [ ] Uptime monitoring configured
- [ ] Alert channels configured (email/Slack)
- [ ] Grafana dashboards created
- [ ] On-call rotation established (PagerDuty)

## Regular Monitoring Tasks

### Daily
- Check error logs
- Review alert notifications
- Monitor system metrics

### Weekly
- Review performance trends
- Check disk usage
- Analyze slow queries
- Review error patterns

### Monthly
- Capacity planning review
- Cost optimization
- Performance optimization
- Update monitoring thresholds
