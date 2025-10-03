#!/bin/bash
################################################################################
# Atlassian Setup Script with SSL and Nginx Reverse Proxy
#
# Description: Automates the setup of Atlassian applications with:
#              - Let's Encrypt SSL certificates
#              - Nginx reverse proxy with HTTPS
#              - Automatic license generation
#
# Usage: sudo ./setup-atlassian.sh [OPTIONS]
################################################################################

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Print colored message
print_message() {
    echo -e "${1}${2}${NC}"
}

# Print section header
print_header() {
    echo ""
    print_message "$CYAN" "═══════════════════════════════════════════════════════════════"
    print_message "$CYAN" "$1"
    print_message "$CYAN" "═══════════════════════════════════════════════════════════════"
}

# Print usage information
print_usage() {
    cat << EOF
Usage: $0 [OPTIONS]

Required Options:
    -c, --container NAME        Container name (e.g., jira, confluence)
    -a, --app CODE             Application product code
    -o, --organization NAME    Company/Organization name
    -e, --email ADDRESS        Email address for SSL certificate
    -s, --serverid ID          Server ID from application setup (XXXX-XXXX-XXXX-XXXX)
    -d, --domain DOMAIN        Domain name for SSL certificate

Optional:
    -p, --port PORT            Internal application port (auto-detected if not provided)
    -h, --help                 Show this help message

Application Product Codes:
    jira        - JIRA Software (Data Center)
    jsm         - JIRA Service Management
    jc          - JIRA Core
    jsd         - JIRA Service Desk
    conf        - Confluence
    bamboo      - Bamboo
    bitbucket   - Bitbucket
    fisheye     - FishEye
    crucible    - Crucible

Example:
    sudo $0 \\
        --container jira \\
        --app jira \\
        --organization "MyCompany" \\
        --email admin@example.com \\
        --serverid B0WU-KTJJ-9ZRY-V962 \\
        --domain jira.example.com

EOF
}

# Validate Server ID format
validate_server_id() {
    local server_id=$1
    if [[ ! $server_id =~ ^[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}$ ]]; then
        print_message "$RED" "Error: Invalid Server ID format"
        print_message "$YELLOW" "Expected format: XXXX-XXXX-XXXX-XXXX (e.g., B0WU-KTJJ-9ZRY-V962)"
        exit 1
    fi
}

# Validate email format
validate_email() {
    local email=$1
    if [[ ! $email =~ ^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$ ]]; then
        print_message "$RED" "Error: Invalid email format"
        exit 1
    fi
}

# Validate domain format
validate_domain() {
    local domain=$1
    if [[ ! $domain =~ ^[a-zA-Z0-9]([a-zA-Z0-9.-]{0,253}[a-zA-Z0-9])?$ ]] || [[ ! $domain =~ \. ]]; then
        print_message "$RED" "Error: Invalid domain format"
        print_message "$YELLOW" "Domain must be in format: example.com or subdomain.example.com"
        exit 1
    fi
}

# Check if running as root
check_root() {
    if [ "$EUID" -ne 0 ]; then
        print_message "$RED" "Error: This script must be run as root (use sudo)"
        exit 1
    fi
}

# Check if container exists and is running
check_container() {
    local container=$1
    
    if ! docker ps --format '{{.Names}}' | grep -q "^${container}$"; then
        print_message "$RED" "Error: Container '${container}' not found or not running"
        print_message "$YELLOW" "Available containers:"
        docker ps --format "  - {{.Names}}"
        exit 1
    fi
    
    print_message "$GREEN" "✓ Container '${container}' is running"
}

# Detect container port
detect_container_port() {
    local container=$1
    
    # Try common Atlassian ports
    local port=$(docker port "$container" 2>/dev/null | grep -E "8080|8090|8085|7990" | head -1 | awk -F: '{print $2}')
    
    if [ -z "$port" ]; then
        print_message "$YELLOW" "⚠ Warning: Could not auto-detect port, using default 8080"
        port="8080"
    fi
    
    echo "$port"
}

# Install certbot if needed
install_certbot() {
    if ! command -v certbot &> /dev/null; then
        print_message "$YELLOW" "Installing certbot..."
        
        apt-get update -qq
        apt-get install -y -qq certbot python3-certbot-nginx > /dev/null
        
        print_message "$GREEN" "✓ Certbot installed"
    else
        print_message "$GREEN" "✓ Certbot already installed"
    fi
}

# Generate SSL certificate
generate_ssl_certificate() {
    local domain=$1
    local email=$2
    
    print_message "$YELLOW" "Generating SSL certificate for ${domain}..."
    
    # Check if certificate already exists
    if [ -d "/etc/letsencrypt/live/${domain}" ]; then
        print_message "$YELLOW" "⚠ Certificate already exists for ${domain}"
        read -p "Do you want to regenerate it? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            print_message "$GREEN" "✓ Using existing certificate"
            return 0
        fi
    fi
    
    # Stop services that might use port 80
    systemctl stop nginx 2>/dev/null || true
    docker stop nginx 2>/dev/null || true
    
    # Generate certificate
    certbot certonly --standalone \
        --non-interactive \
        --agree-tos \
        --email "$email" \
        -d "$domain" \
        --quiet
    
    if [ $? -ne 0 ]; then
        print_message "$RED" "Error: Failed to generate SSL certificate"
        print_message "$YELLOW" "Please ensure:"
        echo "  - Domain DNS is pointing to this server"
        echo "  - Port 80 is open and accessible"
        echo "  - No other service is using port 80"
        exit 1
    fi
    
    print_message "$GREEN" "✓ SSL certificate generated successfully"
}

# Create Nginx configuration
create_nginx_config() {
    local domain=$1
    local container=$2
    local port=$3
    
    print_message "$YELLOW" "Creating Nginx configuration..."
    
    local config_dir="./nginx/conf.d"
    mkdir -p "$config_dir"
    
    local config_file="${config_dir}/${container}.conf"
    
    cat > "$config_file" << EOF
# HTTP - Redirect to HTTPS
server {
    listen 80;
    listen [::]:80;
    server_name ${domain};
    
    location /.well-known/acme-challenge/ {
        root /var/www/certbot;
    }
    
    location / {
        return 301 https://\$server_name\$request_uri;
    }
}

# HTTPS - Reverse Proxy to ${container}
server {
    listen 443 ssl http2;
    listen [::]:443 ssl http2;
    
    server_name ${domain};
    
    # SSL Configuration
    ssl_certificate /etc/letsencrypt/live/${domain}/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/${domain}/privkey.pem;
    
    ssl_session_timeout 1d;
    ssl_session_cache shared:SSL:50m;
    ssl_session_tickets off;
    
    # Modern SSL protocols
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers 'ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384';
    ssl_prefer_server_ciphers off;
    
    # HSTS (optional, uncomment to enable)
    # add_header Strict-Transport-Security "max-age=63072000" always;
    
    # Large file upload support
    client_max_body_size 100M;
    
    # Proxy settings
    location / {
        proxy_pass http://${container}:${port};
        
        # Required headers for Atlassian applications
        proxy_set_header X-Forwarded-Host \$host;
        proxy_set_header X-Forwarded-Server \$host;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header Host \$host;
        
        # Disable buffering for better performance
        proxy_buffering off;
        proxy_redirect off;
        
        # WebSocket support (for real-time features)
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        
        # Timeouts
        proxy_connect_timeout 90;
        proxy_send_timeout 90;
        proxy_read_timeout 90;
    }
    
    # Logging
    error_log /var/log/nginx/${container}_error.log;
    access_log /var/log/nginx/${container}_access.log;
}
EOF
    
    print_message "$GREEN" "✓ Nginx configuration created: ${config_file}"
}

# Deploy Nginx container
deploy_nginx() {
    local domain=$1
    
    print_message "$YELLOW" "Deploying Nginx container..."
    
    # Stop and remove existing nginx container
    if docker ps -a --format '{{.Names}}' | grep -q "^nginx$"; then
        print_message "$YELLOW" "  Stopping existing nginx container..."
        docker stop nginx > /dev/null 2>&1 || true
        docker rm nginx > /dev/null 2>&1 || true
    fi
    
    # Ensure docker network exists
    if ! docker network ls | grep -q "ronix-net"; then
        print_message "$YELLOW" "  Creating docker network 'ronix-net'..."
        docker network create --driver bridge ronix-net > /dev/null
    fi
    
    # Start nginx container
    docker run -d \
        --name nginx \
        --network ronix-net \
        --restart always \
        -p 80:80 \
        -p 443:443 \
        -v "$(pwd)/nginx/conf.d:/etc/nginx/conf.d:ro" \
        -v "/etc/letsencrypt:/etc/letsencrypt:ro" \
        nginx:latest \
        > /dev/null
    
    # Wait for nginx to start
    sleep 2
    
    # Test nginx configuration
    if docker exec nginx nginx -t > /dev/null 2>&1; then
        print_message "$GREEN" "✓ Nginx deployed and configured successfully"
    else
        print_message "$RED" "Error: Nginx configuration test failed"
        docker logs nginx --tail 20
        exit 1
    fi
}

# Generate Atlassian license
generate_license() {
    local container=$1
    local email=$2
    local org=$3
    local app=$4
    local server_id=$5
    
    print_message "$YELLOW" "Generating Data Center license for ${app}..."
    
    # Find atlassian-agent.jar in container
    local agent_path=$(docker exec "$container" find / -name "atlassian-agent*.jar" 2>/dev/null | head -1)
    
    if [ -z "$agent_path" ]; then
        print_message "$RED" "Error: atlassian-agent.jar not found in container"
        print_message "$YELLOW" "Please ensure the container has atlassian-agent.jar installed"
        exit 1
    fi
    
    print_message "$GREEN" "✓ Found agent: ${agent_path}"
    
    # Generate license with Data Center flag (-d)
    local license_output=$(docker exec "$container" java -jar "$agent_path" \
        -d \
        -m "$email" \
        -o "$org" \
        -p "$app" \
        -s "$server_id" 2>&1)
    
    if [ $? -ne 0 ]; then
        print_message "$RED" "Error: Failed to generate license"
        echo "$license_output"
        exit 1
    fi
    
    # Extract license key
    local license_key=$(echo "$license_output" | awk '/^[A-Z]/{p=1} p{printf "%s", $0} /^$/{if(p) exit}' | tr -d '\n\r' | sed 's/[[:space:]]*$//')
    
    if [ -z "$license_key" ] || [ ${#license_key} -lt 50 ]; then
        print_message "$RED" "Error: Failed to extract license key"
        print_message "$YELLOW" "Raw output:"
        echo "$license_output"
        exit 1
    fi
    
    # Display license
    print_header "License Key Generated"
    echo ""
    print_message "$GREEN" "Your Data Center License Key:"
    print_message "$YELLOW" "─────────────────────────────────────────────────────────────"
    echo ""
    echo "$license_key"
    echo ""
    print_message "$YELLOW" "─────────────────────────────────────────────────────────────"
}

# Display summary and next steps
display_summary() {
    local domain=$1
    local container=$2
    local port=$3
    
    print_header "Setup Completed Successfully!"
    
    echo ""
    print_message "$GREEN" "Configuration Summary:"
    echo "  - Container: ${container}"
    echo "  - Domain: ${domain}"
    echo "  - Internal Port: ${port}"
    echo "  - SSL Certificate: /etc/letsencrypt/live/${domain}/"
    echo "  - Nginx Config: ./nginx/conf.d/${container}.conf"
    echo ""
    
    print_message "$YELLOW" "Next Steps:"
    echo "  1. Copy the license key shown above"
    echo "  2. Open your browser: https://${domain}"
    echo "  3. Paste the license key in the application setup wizard"
    echo "  4. Complete the setup process"
    echo ""
    
    print_message "$CYAN" "Useful Commands:"
    echo "  - View nginx logs: docker logs nginx"
    echo "  - View app logs: docker logs ${container}"
    echo "  - Restart nginx: docker restart nginx"
    echo "  - Renew SSL cert: certbot renew && docker restart nginx"
    echo ""
}

# Parse command line arguments
parse_arguments() {
    CONTAINER=""
    APP=""
    ORGANIZATION=""
    EMAIL=""
    SERVERID=""
    DOMAIN=""
    PORT=""
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            -c|--container)
                CONTAINER="$2"
                shift 2
                ;;
            -a|--app)
                APP="$2"
                shift 2
                ;;
            -o|--organization)
                ORGANIZATION="$2"
                shift 2
                ;;
            -e|--email)
                EMAIL="$2"
                shift 2
                ;;
            -s|--serverid)
                SERVERID="$2"
                shift 2
                ;;
            -d|--domain)
                DOMAIN="$2"
                shift 2
                ;;
            -p|--port)
                PORT="$2"
                shift 2
                ;;
            -h|--help)
                print_usage
                exit 0
                ;;
            *)
                print_message "$RED" "Unknown option: $1"
                print_usage
                exit 1
                ;;
        esac
    done
    
    # Validate required parameters
    if [ -z "$CONTAINER" ] || [ -z "$APP" ] || [ -z "$ORGANIZATION" ] || \
       [ -z "$EMAIL" ] || [ -z "$SERVERID" ] || [ -z "$DOMAIN" ]; then
        print_message "$RED" "Error: Missing required parameters"
        echo ""
        print_usage
        exit 1
    fi
}

# Main execution flow
main() {
    print_header "Atlassian Setup Script"
    
    # Parse arguments
    parse_arguments "$@"
    
    # Validate inputs
    check_root
    validate_server_id "$SERVERID"
    validate_email "$EMAIL"
    validate_domain "$DOMAIN"
    
    # Check container
    check_container "$CONTAINER"
    
    # Detect or use provided port
    if [ -z "$PORT" ]; then
        PORT=$(detect_container_port "$CONTAINER")
        print_message "$GREEN" "✓ Detected port: ${PORT}"
    else
        print_message "$GREEN" "✓ Using port: ${PORT}"
    fi
    
    # Display configuration
    print_header "Configuration"
    echo ""
    echo "  Container:     ${CONTAINER}"
    echo "  Application:   ${APP}"
    echo "  Organization:  ${ORGANIZATION}"
    echo "  Email:         ${EMAIL}"
    echo "  Server ID:     ${SERVERID}"
    echo "  Domain:        ${DOMAIN}"
    echo "  Port:          ${PORT}"
    echo ""
    
    # Execute setup steps
    print_header "Step 1: SSL Certificate"
    install_certbot
    generate_ssl_certificate "$DOMAIN" "$EMAIL"
    
    print_header "Step 2: Nginx Configuration"
    create_nginx_config "$DOMAIN" "$CONTAINER" "$PORT"
    
    print_header "Step 3: Deploy Nginx"
    deploy_nginx "$DOMAIN"
    
    print_header "Step 4: Generate License"
    generate_license "$CONTAINER" "$EMAIL" "$ORGANIZATION" "$APP" "$SERVERID"
    
    # Display summary
    display_summary "$DOMAIN" "$CONTAINER" "$PORT"
}

# Run main function with all arguments
main "$@"
