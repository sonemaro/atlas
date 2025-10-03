# Atlassian Setup Project - Quick Reference

## Installation Steps

### 1. Install Docker
```bash
sudo ./install-docker.sh
```

### 2. Download Atlassian Agent
Place `atlassian-agent.jar` in the `compose/agent/` directory:
```bash
mkdir -p compose/agent
# Download or copy atlassian-agent.jar to compose/agent/
```

### 3. Start Atlassian Application
```bash
# Create network first
docker network create --driver bridge ronix-net

# Start JIRA
docker-compose -f compose/jira-compose.yml up -d

# Or Confluence
docker-compose -f compose/confluence-compose.yml up -d

# Check logs
docker logs jira -f
```

### 4. Get Server ID
1. Open browser: `http://your-server-ip:8081` (JIRA) or `:8090` (Confluence)
2. Complete initial setup
3. Copy Server ID from license page (format: XXXX-XXXX-XXXX-XXXX)

### 5. Run Setup Script
```bash
sudo ./setup-atlassian.sh \
    --container jira \
    --app jira \
    --organization "MyCompany" \
    --email admin@example.com \
    --serverid XXXX-XXXX-XXXX-XXXX \
    --domain jira.example.com
```

### 6. Apply License
1. Copy license key from script output
2. Paste into application setup wizard
3. Access via: `https://jira.example.com`

---

## Command Quick Reference

### Docker Commands
```bash
# View containers
docker ps

# View logs
docker logs jira -f

# Restart container
docker restart jira

# Stop container
docker stop jira

# Remove container
docker stop jira && docker rm jira
```

### Docker Compose Commands
```bash
# Start services
docker-compose -f compose/jira-compose.yml up -d

# Stop services
docker-compose -f compose/jira-compose.yml down

# View logs
docker-compose -f compose/jira-compose.yml logs -f

# Restart services
docker-compose -f compose/jira-compose.yml restart
```

### Nginx Commands
```bash
# View nginx logs
docker logs nginx

# Test nginx config
docker exec nginx nginx -t

# Reload nginx
docker exec nginx nginx -s reload

# Restart nginx
docker restart nginx
```

### SSL Certificate Commands
```bash
# Check certificate
sudo certbot certificates

# Renew certificate
sudo certbot renew

# Renew and restart nginx
sudo certbot renew && docker restart nginx

# Delete certificate
sudo certbot delete --cert-name your-domain.com
```

### License Generation (Manual)
```bash
# Generate license manually
docker exec jira java -jar /atlassian-agent.jar \
    -d \
    -m your@email.com \
    -o "YourCompany" \
    -p jira \
    -s XXXX-XXXX-XXXX-XXXX
```

---

## Port Reference

| Application | HTTP Port | Additional Ports |
|-------------|-----------|------------------|
| JIRA | 8081 | - |
| Confluence | 8090 | 8091 |
| Bamboo | 8085 | 54663 |
| Bitbucket | 7990 | 7999 |
| FishEye | 8088 | - |

---

## Product Codes

| Application | Code |
|-------------|------|
| JIRA Software | `jira` |
| JIRA Service Management | `jsm` |
| JIRA Core | `jc` |
| JIRA Service Desk | `jsd` |
| Confluence | `conf` |
| Bamboo | `bamboo` |
| Bitbucket | `bitbucket` |
| FishEye | `fisheye` |
| Crucible | `crucible` |

---

## File Locations

- **Docker Compose files:** `compose/`
- **Nginx configs:** `nginx/conf.d/`
- **SSL certificates:** `/etc/letsencrypt/live/`
- **Setup script:** `setup-atlassian.sh`
- **Docker install script:** `install-docker.sh`

---

## Troubleshooting Quick Fixes

### 502 Bad Gateway
```bash
docker network connect ronix-net nginx
docker restart nginx
```

### Certificate Error
```bash
sudo certbot renew
docker restart nginx
```

### Container Won't Start
```bash
docker logs jira --tail 100
docker-compose -f compose/jira-compose.yml restart
```

### Can't Generate License
```bash
docker exec jira find / -name "atlassian-agent*.jar"
```

---

## Useful Commands

### System Cleanup
```bash
# Remove stopped containers
docker container prune -f

# Remove unused images
docker image prune -a -f

# Remove unused volumes
docker volume prune -f

# Clean everything
docker system prune -a --volumes -f
```

### Check Status
```bash
# All containers
docker ps -a

# Specific container
docker ps | grep jira

# Networks
docker network ls

# Volumes
docker volume ls
```

### Backup

```bash
# Backup database
docker exec postgressql-jira pg_dump -U jira jira > jira_backup.sql

# Backup volumes
docker run --rm -v jira-vol:/data -v $(pwd):/backup ubuntu tar czf /backup/jira-backup.tar.gz /data
```

### Restore

```bash
# Restore database
cat jira_backup.sql | docker exec -i postgressql-jira psql -U jira jira

# Restore volumes
docker run --rm -v jira-vol:/data -v $(pwd):/backup ubuntu tar xzf /backup/jira-backup.tar.gz -C /
```

---

For detailed troubleshooting, see: `docs/troubleshooting.md`
