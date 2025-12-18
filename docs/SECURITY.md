# Security Hardening Guide

## Environment Variables

### AWS Secrets Manager

Never commit `.env` files. Use AWS Secrets Manager for production:

```bash
# Create secret
aws secretsmanager create-secret \
  --name focusdrive/production \
  --secret-string file://secrets.json
```

**secrets.json example:**
```json
{
  "DATABASE_URL": "postgresql://user:pass@host:5432/db",
  "REDIS_URL": "redis://host:6379",
  "JWT_SECRET": "your-super-secret-key",
  "SENTRY_DSN": "https://xxx@sentry.io/xxx"
}
```

### Retrieve secrets in application:

```typescript
import { SecretsManagerClient, GetSecretValueCommand } from "@aws-sdk/client-secrets-manager";

const client = new SecretsManagerClient({ region: "us-east-1" });
const response = await client.send(
  new GetSecretValueCommand({ SecretId: "focusdrive/production" })
);
const secrets = JSON.parse(response.SecretString);
```

## Firewall Rules

### UFW Configuration (Ubuntu)

```bash
# Default deny
sudo ufw default deny incoming
sudo ufw default allow outgoing

# Allow essential services
sudo ufw allow 80/tcp      # HTTP
sudo ufw allow 443/tcp     # HTTPS
sudo ufw allow 22/tcp      # SSH (restrict to your IP if possible)

# Enable firewall
sudo ufw enable

# Check status
sudo ufw status verbose
```

### AWS Security Groups

Configure EC2 security groups:

**Inbound Rules:**
- Port 80 (HTTP) - 0.0.0.0/0
- Port 443 (HTTPS) - 0.0.0.0/0
- Port 22 (SSH) - Your IP only

**Outbound Rules:**
- All traffic - 0.0.0.0/0 (for package updates, API calls)

## Database Security

### PostgreSQL Security

**1. Enable SSL connections:**
```sql
-- Require SSL for all connections
ALTER SYSTEM SET ssl = on;
SELECT pg_reload_conf();
```

**2. Restrict to VPC only:**
- In AWS RDS, set VPC security group
- Do NOT allow public access
- Use private subnets

**3. Strong passwords:**
```bash
# Generate strong password
openssl rand -base64 32
```

**4. Rotate credentials regularly:**
```bash
# Change password every 90 days
ALTER USER postgres PASSWORD 'new_secure_password';
```

**5. Database user permissions:**
```sql
-- Create application user with limited permissions
CREATE USER focusdrive_app WITH PASSWORD 'secure_password';
GRANT CONNECT ON DATABASE focusdrive TO focusdrive_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO focusdrive_app;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO focusdrive_app;
```

### Connection Security

**Use connection pooling with SSL:**
```typescript
import { Pool } from 'pg';

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: {
    rejectUnauthorized: true,
    ca: fs.readFileSync('/path/to/ca-cert.pem').toString()
  },
  max: 20,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 2000,
});
```

## API Security

### 1. Rate Limiting

```typescript
import rateLimit from 'express-rate-limit';

const limiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 100, // limit each IP to 100 requests per windowMs
  message: 'Too many requests from this IP'
});

app.use('/api/', limiter);
```

### 2. API Keys for Devices

```typescript
import crypto from 'crypto';

// Generate API key for device
function generateApiKey(): string {
  return crypto.randomBytes(32).toString('hex');
}

// Middleware to verify API key
function verifyApiKey(req, res, next) {
  const apiKey = req.headers['x-api-key'];

  if (!apiKey) {
    return res.status(401).json({ error: 'API key required' });
  }

  // Verify API key in database
  // ...

  next();
}

app.use('/api/devices', verifyApiKey);
```

### 3. JWT Configuration

```typescript
import jwt from 'jsonwebtoken';

// Short expiration time
const token = jwt.sign(
  { userId: user.id },
  process.env.JWT_SECRET,
  { expiresIn: '1h' } // Short expiration
);

// Verify with strong secret
jwt.verify(token, process.env.JWT_SECRET, (err, decoded) => {
  if (err) {
    return res.status(401).json({ error: 'Invalid token' });
  }
  // ...
});
```

### 4. CORS Configuration

```typescript
import cors from 'cors';

const corsOptions = {
  origin: process.env.ALLOWED_ORIGINS?.split(',') || ['https://focusdrive.com'],
  optionsSuccessStatus: 200,
  credentials: true
};

app.use(cors(corsOptions));
```

### 5. Helmet for Security Headers

```typescript
import helmet from 'helmet';

app.use(helmet({
  contentSecurityPolicy: {
    directives: {
      defaultSrc: ["'self'"],
      styleSrc: ["'self'", "'unsafe-inline'"],
      scriptSrc: ["'self'"],
      imgSrc: ["'self'", "data:", "https:"],
    },
  },
  hsts: {
    maxAge: 31536000,
    includeSubDomains: true,
    preload: true
  }
}));
```

## Input Validation & Sanitization

### 1. Validate all inputs

```typescript
import { body, validationResult } from 'express-validator';

app.post('/api/users',
  body('email').isEmail().normalizeEmail(),
  body('password').isLength({ min: 8 }),
  body('name').trim().escape(),
  (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({ errors: errors.array() });
    }
    // Process request
  }
);
```

### 2. Prevent SQL Injection

```typescript
// Always use parameterized queries
const result = await pool.query(
  'SELECT * FROM users WHERE email = $1',
  [email]
);

// NEVER do this:
// const result = await pool.query(`SELECT * FROM users WHERE email = '${email}'`);
```

### 3. Prevent XSS

```typescript
import DOMPurify from 'isomorphic-dompurify';

// Sanitize user input
const cleanInput = DOMPurify.sanitize(userInput);
```

## SSL/TLS Configuration

### Let's Encrypt SSL Certificate

```bash
# Install certbot
sudo apt-get install certbot python3-certbot-nginx

# Get certificate
sudo certbot --nginx -d api.focusdrive.com

# Auto-renewal (certbot sets this up automatically)
sudo certbot renew --dry-run
```

### Nginx SSL Configuration

Strong SSL configuration is in `/deployment/nginx.conf`

## Logging & Audit

### 1. Security Logging

```typescript
import winston from 'winston';

const logger = winston.createLogger({
  level: 'info',
  format: winston.format.json(),
  transports: [
    new winston.transports.File({ filename: 'security.log' })
  ]
});

// Log security events
logger.info('Login attempt', {
  userId: user.id,
  ip: req.ip,
  timestamp: new Date()
});

logger.warn('Failed login', {
  email: req.body.email,
  ip: req.ip,
  timestamp: new Date()
});
```

### 2. Monitor Failed Login Attempts

```typescript
// Block after 5 failed attempts
const failedLogins = new Map();

function checkFailedLogins(ip: string): boolean {
  const attempts = failedLogins.get(ip) || 0;
  if (attempts >= 5) {
    return false; // Blocked
  }
  return true;
}

function recordFailedLogin(ip: string) {
  const attempts = failedLogins.get(ip) || 0;
  failedLogins.set(ip, attempts + 1);

  // Reset after 15 minutes
  setTimeout(() => {
    failedLogins.delete(ip);
  }, 15 * 60 * 1000);
}
```

## Compliance

### GDPR Compliance

**1. Data deletion endpoint:**
```typescript
app.delete('/api/users/:id/data', async (req, res) => {
  // Verify user identity
  // Delete all user data
  await pool.query('DELETE FROM users WHERE id = $1', [req.params.id]);
  await pool.query('DELETE FROM sessions WHERE user_id = $1', [req.params.id]);
  // ... delete from all tables

  res.json({ message: 'Data deleted successfully' });
});
```

**2. Data export:**
```typescript
app.get('/api/users/:id/export', async (req, res) => {
  // Gather all user data
  const userData = await gatherUserData(req.params.id);

  res.json(userData);
});
```

**3. Consent tracking:**
```typescript
interface UserConsent {
  userId: string;
  consentType: string;
  granted: boolean;
  timestamp: Date;
  ipAddress: string;
}
```

### Data Retention Policy

```sql
-- Delete old events (90 days)
DELETE FROM events WHERE created_at < NOW() - INTERVAL '90 days';

-- Delete old sessions (1 year)
DELETE FROM sessions WHERE created_at < NOW() - INTERVAL '1 year';

-- Delete old logs (30 days)
DELETE FROM logs WHERE created_at < NOW() - INTERVAL '30 days';
```

## Security Checklist

- [ ] Environment variables in AWS Secrets Manager
- [ ] Firewall configured (UFW/Security Groups)
- [ ] Database SSL enabled
- [ ] Database access restricted to VPC
- [ ] Strong database passwords
- [ ] Rate limiting enabled
- [ ] API key authentication for devices
- [ ] JWT with short expiration
- [ ] CORS properly configured
- [ ] Helmet security headers
- [ ] Input validation on all endpoints
- [ ] SQL injection prevention (parameterized queries)
- [ ] XSS prevention (input sanitization)
- [ ] SSL certificate installed
- [ ] Security logging enabled
- [ ] Failed login monitoring
- [ ] GDPR compliance endpoints
- [ ] Data retention policy implemented
- [ ] Regular security audits scheduled

## Regular Security Tasks

### Weekly
- Review security logs
- Check for failed login attempts
- Monitor unusual API activity

### Monthly
- Update dependencies (`npm audit fix`)
- Review access logs
- Rotate API keys if needed

### Quarterly
- Full security audit
- Penetration testing
- Update SSL certificates if needed
- Review and update security policies

## Security Incident Response

### If compromised:

1. **Immediate Actions:**
   - Take affected systems offline
   - Change all passwords and API keys
   - Revoke all active sessions
   - Review access logs

2. **Investigation:**
   - Identify entry point
   - Assess damage
   - Document incident

3. **Recovery:**
   - Restore from clean backups
   - Apply security patches
   - Implement additional controls

4. **Post-Incident:**
   - Notify affected users
   - Update security measures
   - Document lessons learned

## Contact

For security issues, contact: security@focusdrive.com
