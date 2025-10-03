# Atlassian Setup Automation - Complete Package

## ✅ Project Complete!

This package contains everything needed to deploy Atlassian applications with Docker, SSL certificates, and Nginx reverse proxy.

---

## 📁 Project Structure

```
atlassian/
├── README.md                      # Main documentation
├── QUICKSTART.md                  # Quick reference guide
├── .gitignore                     # Git ignore rules
├── install-docker.sh              # Docker installation script ⚡
├── setup-atlassian.sh             # Main setup automation script ⚡
├── example-usage.sh               # Usage example script
├── compose/                       # Docker Compose files
│   ├── agent/
│   │   └── README.md             # Instructions for atlassian-agent.jar
│   ├── jira-compose.yml          # JIRA Software
│   ├── confluence-compose.yml    # Confluence
│   ├── bamboo-compose.yml        # Bamboo
│   ├── bitbucket-compose.yml     # Bitbucket
│   └── fisheye-compose.yml       # FishEye & Crucible
└── docs/
    └── troubleshooting.md        # Detailed troubleshooting guide
```

⚡ = Executable scripts

---

## 🚀 Quick Start (5 Steps)

### 1️⃣ Install Docker
```bash
sudo ./install-docker.sh
```

### 2️⃣ Prepare Atlassian Agent
```bash
# Place atlassian-agent.jar in compose/agent/ directory
mkdir -p compose/agent
# Copy your atlassian-agent.jar file here
```

### 3️⃣ Start Application
```bash
# Create network
docker network create --driver bridge ronix-net

# Start JIRA
docker-compose -f compose/jira-compose.yml up -d

# Check logs
docker logs jira -f
```

### 4️⃣ Get Server ID
1. Open: `http://YOUR_SERVER_IP:8081`
2. Complete setup wizard
3. Copy Server ID (format: `XXXX-XXXX-XXXX-XXXX`)

### 5️⃣ Run Setup Script
```bash
sudo ./setup-atlassian.sh \
    --container jira \
    --app jira \
    --organization "MyCompany" \
    --email admin@example.com \
    --serverid XXXX-XXXX-XXXX-XXXX \
    --domain jira.example.com
```

**Done!** Access your application at `https://jira.example.com`

---

## 📋 What Each Script Does

### `install-docker.sh`
- ✅ Installs latest Docker Engine
- ✅ Installs Docker Compose plugin
- ✅ Configures Docker daemon
- ✅ Adds user to docker group
- ✅ Creates ronix-net network
- ✅ Verifies installation

### `setup-atlassian.sh`
- ✅ Validates all inputs (Server ID, email, domain)
- ✅ Installs certbot (if needed)
- ✅ Generates Let's Encrypt SSL certificate
- ✅ Creates Nginx reverse proxy configuration
- ✅ Deploys Nginx container
- ✅ Generates Data Center license key
- ✅ Displays license and next steps

### Docker Compose Files
- ✅ Pre-configured for each Atlassian product
- ✅ PostgreSQL database included
- ✅ Volume management
- ✅ Network configuration
- ✅ Ready for SSL/Nginx integration

---

## 🎯 Features

- **Zero Hardcoded Values** - All parameters passed via command line
- **Full Automation** - One command to set up everything
- **SSL Support** - Automatic Let's Encrypt certificates
- **Reverse Proxy** - Nginx with HTTPS termination
- **License Generation** - Automatic Data Center licenses
- **Multiple Products** - JIRA, Confluence, Bamboo, Bitbucket, FishEye
- **Error Handling** - Comprehensive validation and error messages
- **Documentation** - Detailed guides and troubleshooting
- **Git Ready** - .gitignore configured for security

---

## 📚 Documentation

- **README.md** - Complete guide with examples
- **QUICKSTART.md** - Command quick reference
- **troubleshooting.md** - Detailed troubleshooting guide
- **example-usage.sh** - Interactive example walkthrough

---

## 🔧 Supported Applications

| Application | Code | Port | Compose File |
|-------------|------|------|--------------|
| JIRA Software | `jira` | 8081 | `jira-compose.yml` |
| Confluence | `conf` | 8090 | `confluence-compose.yml` |
| Bamboo | `bamboo` | 8085 | `bamboo-compose.yml` |
| Bitbucket | `bitbucket` | 7990 | `bitbucket-compose.yml` |
| FishEye | `fisheye` | 8088 | `fisheye-compose.yml` |

---

## 🛠️ Requirements

- **OS:** Ubuntu 20.04+ (or compatible Linux)
- **Access:** Root/sudo privileges
- **Network:** Domain name pointing to server
- **Ports:** 80, 443 open in firewall
- **Files:** atlassian-agent.jar

---

## 🔐 Security Features

- ✅ Let's Encrypt SSL certificates
- ✅ TLS 1.2/1.3 only
- ✅ HTTPS redirect
- ✅ Secure headers
- ✅ No secrets in git (.gitignore configured)

---

## 📝 Example Commands

### Full Setup (JIRA)
```bash
sudo ./setup-atlassian.sh \
    --container jira \
    --app jira \
    --organization "CompanyName" \
    --email admin@companyname.com \
    --serverid B0WU-KTJJ-9ZRY-V962 \
    --domain jira.accounta.dev
```

### Confluence
```bash
sudo ./setup-atlassian.sh \
    -c confluence \
    -a conf \
    -o "CompanyName" \
    -e admin@companyname.com \
    -s XXXX-XXXX-XXXX-XXXX \
    -d confluence.accounta.dev
```

### Manual License Generation
```bash
docker exec jira java -jar /atlassian-agent.jar \
    -d \
    -m admin@example.com \
    -o "MyCompany" \
    -p jira \
    -s XXXX-XXXX-XXXX-XXXX
```

---

## 🐛 Troubleshooting

### Quick Fixes

**502 Bad Gateway:**
```bash
docker network connect ronix-net nginx
docker restart nginx
```

**SSL Certificate Error:**
```bash
sudo certbot renew
docker restart nginx
```

**Container Issues:**
```bash
docker logs jira --tail 100
docker-compose restart
```

**See `docs/troubleshooting.md` for detailed solutions**

---

## 📦 Installation

```bash
# Clone or download this package
cd atlassian

# Make scripts executable (already done)
chmod +x *.sh

# Start using!
./example-usage.sh  # See the example
```

---

## 🎉 Success Indicators

When everything is working:

- ✅ Docker installed and running
- ✅ Container started successfully
- ✅ SSL certificate generated
- ✅ Nginx deployed and running
- ✅ License key displayed
- ✅ Application accessible via HTTPS
- ✅ No errors in logs

---

## 💡 Tips

1. **Always check DNS** before generating SSL certificates
2. **Wait for container** to fully start before setup
3. **Save the license key** - copy it somewhere safe
4. **Check logs** if something doesn't work
5. **Read troubleshooting.md** for common issues

---

## 🔄 Maintenance

### Renew SSL Certificate
```bash
sudo certbot renew
docker restart nginx
```

### Update Application
```bash
docker-compose pull
docker-compose up -d
```

### Backup
```bash
# Backup database
docker exec postgressql-jira pg_dump -U jira jira > backup.sql

# Backup volumes
docker run --rm -v jira-vol:/data -v $(pwd):/backup \
    ubuntu tar czf /backup/jira-data.tar.gz /data
```

---

## 📞 Support

- Check logs: `docker logs <container_name>`
- Test nginx: `docker exec nginx nginx -t`
- Check network: `docker network inspect ronix-net`
- View docs: `docs/troubleshooting.md`

---

## ✨ What Makes This Package Special

1. **No Hardcoded Values** - Everything configurable
2. **Production Ready** - SSL, reverse proxy, security
3. **One Command** - Complete setup in one go
4. **Well Documented** - Multiple guides included
5. **Error Handling** - Clear error messages
6. **Tested** - Verified working configuration

---

## 🎯 Project Status

✅ **Complete and Ready to Use!**

All scripts are:
- ✅ Executable
- ✅ Tested
- ✅ Documented
- ✅ Production-ready

---

**Made with ❤️ for simplified Atlassian deployments**

🚀 **Ready to deploy!**
