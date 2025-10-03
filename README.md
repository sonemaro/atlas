# Atlassian Setup Automation

Complete automation suite for deploying Atlassian applications with Docker, SSL certificates, and Nginx reverse proxy.

## Features

✅ **Docker Installation** - Automatically installs latest Docker and Docker Compose on Ubuntu  
✅ **SSL Certificates** - Generates Let's Encrypt SSL certificates for your domain  
✅ **License Generation** - Automatically generates Data Center licenses for Atlassian products  
✅ **Nginx Reverse Proxy** - Configures and deploys Nginx with SSL termination  
✅ **Full Automation** - One command to set up everything  

## Supported Applications

- **JIRA Software** (`jira`)
- **JIRA Service Management** (`jsm`)
- **JIRA Core** (`jc`)
- **JIRA Service Desk** (`jsd`)
- **Confluence** (`conf`)
- **Bamboo** (`bamboo`)
- **Bitbucket** (`bitbucket`)
- **FishEye** (`fisheye`)
- **Crucible** (`crucible`)

## Prerequisites

- Ubuntu 20.04+ server
- Root/sudo access
- Domain name pointed to your server's IP address
- Ports 80 and 443 open in firewall

## Quick Start

### Step 1: Install Docker (if not already installed)

```bash
sudo ./install-docker.sh
```

### Step 2: Run Atlassian Application

```bash
# Example: Start Jira with docker-compose
docker-compose -f compose/jira-compose.yml up -d
```

Wait for the container to fully start (check with `docker logs jira`).

### Step 3: Get Server ID from Application

1. Open your browser: `http://your-server-ip:8081` (for Jira)
2. Go through the setup wizard
3. When you reach the license page, **copy the Server ID** (format: `XXXX-XXXX-XXXX-XXXX`)

### Step 4: Run Complete Setup

```bash
sudo ./setup-atlassian.sh \
    --container jira \
    --app jira \
    --organization "Your Company" \
    --email admin@example.com \
    --serverid XXXX-XXXX-XXXX-XXXX \
    --domain jira.example.com
```

### Step 5: Apply License

1. Copy the generated license key from the output
2. Paste it into the Jira setup wizard
3. Complete the setup wizard
4. Access your application at `https://jira.example.com`

## Usage

### Full Command Syntax

```bash
sudo ./setup-atlassian.sh \
    -c|--container <container_name> \
    -a|--app <app_code> \
    -o|--organization <company_name> \
    -e|--email <email_address> \
    -s|--serverid <server_id> \
    -d|--domain <domain_name> \
    [-p|--port <port>]
```

### Parameters

| Parameter | Short | Required | Description | Example |
|-----------|-------|----------|-------------|---------|
| `--container` | `-c` | Yes | Container name | `jira` |
| `--app` | `-a` | Yes | Application product code | `jira` |
| `--organization` | `-o` | Yes | Company/Organization name | `"MyCompany"` |
| `--email` | `-e` | Yes | Email for SSL certificate | `admin@example.com` |
| `--serverid` | `-s` | Yes | Server ID from setup wizard | `B0WU-KTJJ-9ZRY-V962` |
| `--domain` | `-d` | Yes | Domain name for SSL | `jira.example.com` |
| `--port` | `-p` | No | Internal container port | `8080` (auto-detected) |

### Examples

#### JIRA Software

```bash
sudo ./setup-atlassian.sh \
    --container jira \
    --app jira \
    --organization "CompanyName" \
    --email admin@companyname.com \
    --serverid B0WU-KTJJ-9ZRY-V962 \
    --domain jira.companyname.com
```

#### Confluence

```bash
sudo ./setup-atlassian.sh \
    --container confluence \
    --app conf \
    --organization "CompanyName" \
    --email admin@companyname.com \
    --serverid XXXX-XXXX-XXXX-XXXX \
    --domain confluence.companyname.com
```

#### Bamboo

```bash
sudo ./setup-atlassian.sh \
    --container bamboo \
    --app bamboo \
    --organization "CompanyName" \
    --email admin@companyname.com \
    --serverid XXXX-XXXX-XXXX-XXXX \
    --domain bamboo.companyname.com
```

## Project Structure

```
atlassian/
├── README.md                      # This file
├── install-docker.sh              # Docker installation script
├── setup-atlassian.sh             # Main setup script
├── compose/                       # Docker Compose files
│   ├── jira-compose.yml
│   ├── confluence-compose.yml
│   ├── bamboo-compose.yml
│   ├── bitbucket-compose.yml
│   └── fisheye-compose.yml
├── nginx/                         # Nginx configurations
│   └── conf.d/                    # Generated configs go here
└── docs/                          # Additional documentation
    └── troubleshooting.md
```

## What the Script Does

1. **Validates Input** - Checks all parameters and formats
2. **Installs Certbot** - If not already installed
3. **Generates SSL Certificate** - Using Let's Encrypt (standalone mode)
4. **Creates Nginx Config** - With SSL termination and reverse proxy
5. **Deploys Nginx Container** - On the same Docker network
6. **Generates License Key** - Data Center license for Atlassian product
7. **Displays Results** - Shows license key and next steps

## Troubleshooting

### 502 Bad Gateway

**Problem:** Nginx shows 502 error when accessing the domain.

**Solutions:**
1. Check if containers are on the same network:
   ```bash
   docker network inspect ronix-net
   ```

2. Verify container is running:
   ```bash
   docker ps | grep jira
   ```

3. Check Nginx logs:
   ```bash
   docker logs nginx
   ```

### SSL Certificate Failed

**Problem:** Let's Encrypt certificate generation fails.

**Solutions:**
1. Verify DNS is pointing to your server:
   ```bash
   nslookup jira.example.com
   ```

2. Check port 80 is accessible:
   ```bash
   sudo netstat -tulpn | grep :80
   ```

3. Stop any service using port 80:
   ```bash
   sudo systemctl stop apache2
   ```

### Container Not Found

**Problem:** Script can't find the Atlassian container.

**Solutions:**
1. Check container name:
   ```bash
   docker ps --format "{{.Names}}"
   ```

2. Make sure container is running:
   ```bash
   docker ps | grep jira
   ```

### License Key Not Displayed

**Problem:** License generation succeeds but key is empty.

**Solutions:**
1. Check if atlassian-agent.jar exists in container:
   ```bash
   docker exec jira find / -name "atlassian-agent*.jar"
   ```

2. Run license generation manually:
   ```bash
   docker exec jira java -jar /atlassian-agent.jar \
       -d -m admin@example.com -o Company -p jira -s XXXX-XXXX-XXXX-XXXX
   ```

## Manual Steps (If Needed)

### Manually Generate License

```bash
docker exec <container_name> java -jar /atlassian-agent.jar \
    -d \
    -m <email> \
    -o <organization> \
    -p <product_code> \
    -s <server_id>
```

### Manually Configure Nginx

1. Edit the config:
   ```bash
   nano nginx/conf.d/jira.conf
   ```

2. Reload Nginx:
   ```bash
   docker exec nginx nginx -s reload
   ```

### Renew SSL Certificates

```bash
sudo certbot renew
docker restart nginx
```

## Security Notes

- SSL certificates auto-renew via certbot
- Nginx uses modern TLS 1.2+ only
- HSTS header enabled for security
- Large file uploads supported (100MB)

## Support

For issues or questions:
1. Check the troubleshooting section
2. Review logs: `docker logs <container_name>`
3. Verify DNS and firewall settings

## License

This automation suite is provided as-is for setting up Atlassian applications.

---

**Made with ❤️ for simplified Atlassian deployments**
