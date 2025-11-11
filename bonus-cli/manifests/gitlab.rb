# GitLab CE Configuration for VM Installation
# ============================================
# This file is copied to /etc/gitlab/gitlab.rb in the VM

# External URL - accessible from host and cluster
external_url 'http://192.168.57.10:8885'

# SSH port (Vagrant default)
gitlab_rails['gitlab_shell_ssh_port'] = 2222

# Nginx configuration
nginx['listen_port'] = 8885
nginx['listen_https'] = false

# Puma configuration - use port 8886 (internal, not exposed)
puma['port'] = 8886

# GitLab Rails configuration
gitlab_rails['time_zone'] = 'UTC'
gitlab_rails['gitlab_email_enabled'] = false

# PostgreSQL configuration (embedded)
postgresql['shared_buffers'] = "256MB"

# Redis configuration (embedded)
redis['maxmemory'] = "256mb"
redis['maxmemory_policy'] = "allkeys-lru"

# Gitaly configuration
gitaly['configuration'] = {
  'storage' => [
    {
      'name' => 'default',
      'path' => '/var/opt/gitlab/git-data/repositories'
    }
  ]
}

# Disable services not needed for basic Git functionality
# (These are already disabled in CE, but kept for reference)
# registry['enable'] = false
# mattermost['enable'] = false

# Performance tuning for VM
puma['worker_processes'] = 2
puma['min_threads'] = 1
puma['max_threads'] = 4

# Logging
logging['svlogd_size'] = 200 * 1024 * 1024 # 200MB
logging['svlogd_num'] = 30

