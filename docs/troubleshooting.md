# Troubleshooting Guide

Common issues and solutions when setting up Atlassian applications.

## Table of Contents

- [SSL Certificate Issues](#ssl-certificate-issues)
- [Nginx Issues](#nginx-issues)
- [License Generation Issues](#license-generation-issues)
- [Docker Network Issues](#docker-network-issues)
- [Container Issues](#container-issues)
- [Database Issues](#database-issues)

---

## SSL Certificate Issues

### Certificate Generation Fails

**Error:** `Failed to generate SSL certificate`

**Possible Causes:**
1. DNS not pointing to server
2. Port 80 is blocked or in use
3. Firewall blocking access

**Solutions:**

1. **Verify DNS:**
   ```bash
   nslookup your-domain.com
   dig your-domain.com
   ```

2. **Check port 80:**
   ```bash
   sudo netstat -tulpn | grep :80
   sudo lsof -i :80
   ```

3. **Stop conflicting services:**
   ```bash
   sudo systemctl stop apache2
   sudo systemctl stop nginx
   ```

4. **Check firewall:**
   ```bash
   sudo ufw status
   sudo ufw allow 80/tcp
   sudo ufw allow 443/tcp
   ```

### Certificate Already Exists

**Error:** `Certificate already exists for domain`

**Solution:**

Regenerate the certificate:
```bash
sudo certbot delete --cert-name your-domain.com
sudo certbot certonly --standalone -d your-domain.com
```

### Certificate Renewal

Certificates expire after 90 days. Renew them:

```bash
# Manual renewal
sudo certbot renew

# Restart nginx to use new certificate
docker restart nginx

# Set up automatic renewal (cron job)
sudo crontab -e
# Add: 0 0 * * * certbot renew --quiet && docker restart nginx
```

---

## Nginx Issues

### 502 Bad Gateway

**Error:** Nginx shows `502 Bad Gateway`

**Possible Causes:**
1. Containers on different networks
2. Container not running
3. Wrong port configuration

**Solutions:**

1. **Check container status:**
   ```bash
   docker ps | grep jira
   docker logs jira --tail 50
   ```

2. **Check network connectivity:**
   ```bash
   docker network inspect ronix-net
   
   # Test connection from nginx to app
   docker exec nginx ping jira
   docker exec nginx wget -qO- http://jira:8080
   ```

3. **Connect nginx to the same network:**
   ```bash
   docker network connect ronix-net nginx
   docker restart nginx
   ```

4. **Check nginx logs:**
   ```bash
   docker logs nginx
   docker exec nginx cat /var/log/nginx/jira_error.log
   ```

### Nginx Configuration Errors

**Error:** `nginx: configuration file test failed`

**Solution:**

1. **Test configuration:**
   ```bash
   docker exec nginx nginx -t
   ```

2. **Check for syntax errors:**
   ```bash
   cat nginx/conf.d/jira.conf
   ```

3. **Reload nginx:**
   ```bash
   docker exec nginx nginx -s reload
   ```

### Cannot Access via HTTPS

**Solutions:**

1. **Verify certificate paths:**
   ```bash
   ls -la /etc/letsencrypt/live/your-domain.com/
   ```

2. **Check nginx is listening on 443:**
   ```bash
   docker exec nginx netstat -tulpn | grep 443
   ```

3. **Verify port mapping:**
   ```bash
   docker port nginx
   ```

---

## License Generation Issues

### License Key Not Displayed

**Error:** License key is empty or very short

**Possible Causes:**
1. atlassian-agent.jar not found
2. Wrong container name
3. Java not available in container

**Solutions:**

1. **Find the agent jar:**
   ```bash
   docker exec jira find / -name "atlassian-agent*.jar"
   ```

2. **Manually generate license:**
   ```bash
   docker exec jira java -jar /atlassian-agent.jar \
       -d \
       -m your@email.com \
       -o "YourCompany" \
       -p jira \
       -s XXXX-XXXX-XXXX-XXXX
   ```

3. **Check Java version:**
   ```bash
   docker exec jira java -version
   ```

### Invalid License Format

**Error:** `This Jira version doesn't support Server licenses`

**Solution:**

Make sure you're using the `-d` flag for Data Center licenses:
```bash
docker exec jira java -jar /atlassian-agent.jar \
    -d \
    -m your@email.com \
    -o "YourCompany" \
    -p jira \
    -s XXXX-XXXX-XXXX-XXXX
```

### Wrong Product Code

**Product Codes:**
- `jira` - JIRA Software
- `jsm` - JIRA Service Management
- `jc` - JIRA Core
- `jsd` - JIRA Service Desk
- `conf` - Confluence
- `bamboo` - Bamboo
- `bitbucket` - Bitbucket
- `fisheye` - FishEye
- `crucible` - Crucible

---

## Docker Network Issues

### Network Not Found

**Error:** `network ronix-net not found`

**Solution:**

Create the network:
```bash
docker network create --driver bridge ronix-net
```

### Containers Cannot Communicate

**Solution:**

1. **Check which networks containers are on:**
   ```bash
   docker inspect jira --format='{{json .NetworkSettings.Networks}}' | jq
   docker inspect nginx --format='{{json .NetworkSettings.Networks}}' | jq
   ```

2. **Connect containers to the same network:**
   ```bash
   docker network connect ronix-net jira
   docker network connect ronix-net nginx
   ```

3. **Restart containers:**
   ```bash
   docker restart jira nginx
   ```

---

## Container Issues

### Container Not Starting

**Error:** Container exits immediately

**Solutions:**

1. **Check container logs:**
   ```bash
   docker logs jira
   docker logs jira --tail 100 --follow
   ```

2. **Check for port conflicts:**
   ```bash
   sudo netstat -tulpn | grep 8080
   ```

3. **Inspect container:**
   ```bash
   docker inspect jira
   ```

4. **Try starting in interactive mode:**
   ```bash
   docker run -it --rm atlassian/jira-software:latest bash
   ```

### Out of Memory

**Error:** `java.lang.OutOfMemoryError`

**Solution:**

Increase JVM memory in docker-compose.yml:
```yaml
environment:
  JVM_MINIMUM_MEMORY: 1024m
  JVM_MAXIMUM_MEMORY: 4096m
```

Then restart:
```bash
docker-compose restart jira
```

### Container Not Found

**Error:** `Container 'jira' not found`

**Solution:**

1. **List all containers:**
   ```bash
   docker ps -a
   ```

2. **Check container name in compose file**

3. **Start the container:**
   ```bash
   docker-compose -f compose/jira-compose.yml up -d
   ```

---

## Database Issues

### Cannot Connect to Database

**Error:** `Connection refused` or `Unknown database`

**Solutions:**

1. **Check database container:**
   ```bash
   docker ps | grep postgres
   docker logs postgressql-jira
   ```

2. **Verify database credentials match:**
   - Check docker-compose.yml for consistency
   - Username, password, and database name must match

3. **Test database connection:**
   ```bash
   docker exec -it postgressql-jira psql -U jira -d jira
   ```

### Database Takes Too Long to Start

**Solution:**

Add health check to docker-compose.yml:
```yaml
postgressql-jira:
  healthcheck:
    test: ["CMD-SHELL", "pg_isready -U jira"]
    interval: 10s
    timeout: 5s
    retries: 5
```

---

## General Debugging Commands

### View All Logs

```bash
# Application logs
docker logs jira --tail 100 --follow

# Nginx logs
docker logs nginx --tail 100 --follow

# Database logs
docker logs postgressql-jira --tail 100 --follow
```

### Check System Resources

```bash
# Docker disk usage
docker system df

# Container resource usage
docker stats

# System resources
free -h
df -h
```

### Restart Everything

```bash
# Restart specific services
docker restart jira nginx

# Restart all containers
docker-compose restart

# Stop and start fresh
docker-compose down
docker-compose up -d
```

### Clean Up Docker

```bash
# Remove stopped containers
docker container prune

# Remove unused images
docker image prune

# Remove unused volumes
docker volume prune

# Remove unused networks
docker network prune

# Remove everything unused
docker system prune -a
```

---

## Getting Help

If you're still experiencing issues:

1. **Check logs carefully:**
   ```bash
   docker logs <container_name> > container.log
   ```

2. **Verify configuration:**
   - Check docker-compose.yml
   - Check nginx configuration files
   - Verify SSL certificates

3. **Test components individually:**
   - Can you access the app via IP:port directly?
   - Does nginx configuration test pass?
   - Are SSL certificates valid?

4. **Collect diagnostics:**
   ```bash
   docker ps -a
   docker network ls
   docker volume ls
   docker logs jira > jira.log 2>&1
   docker logs nginx > nginx.log 2>&1
   ```

---

**Need more help?** Check the main README.md for examples and usage instructions.
