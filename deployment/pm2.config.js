// PM2 Configuration
// Use with: pm2 start pm2.config.js

module.exports = {
  apps: [
    {
      name: 'focusdrive-api',
      script: './dist/server.js',

      // Instances
      instances: 'max', // Use all CPU cores
      exec_mode: 'cluster',

      // Environment
      env: {
        NODE_ENV: 'production',
        PORT: 5000,
      },

      // Logging
      error_file: './logs/pm2-error.log',
      out_file: './logs/pm2-out.log',
      log_date_format: 'YYYY-MM-DD HH:mm:ss Z',

      // Restart behavior
      watch: false, // Don't watch files in production
      max_memory_restart: '1G',
      exp_backoff_restart_delay: 100,

      // Advanced features
      kill_timeout: 5000,
      listen_timeout: 10000,
      shutdown_with_message: true,

      // Auto restart on crash
      autorestart: true,
      max_restarts: 10,
      min_uptime: '10s',

      // Source map support
      source_map_support: true,

      // Merge logs from all instances
      merge_logs: true,

      // Time zone
      time: true,
    },
  ],

  // Deployment configuration (optional)
  deploy: {
    production: {
      user: 'ubuntu',
      host: 'your-server-ip',
      ref: 'origin/main',
      repo: 'git@github.com:yourusername/FocusDriveAdmin.git',
      path: '/home/ubuntu/FocusDriveAdmin',
      'post-deploy': 'npm install && npm run build && pm2 reload pm2.config.js --env production',
      'pre-setup': '',
      'post-setup': 'npm install',
    },
  },
};
