#!/bin/bash
################################################################################
# Docker Installation Script for Ubuntu
# 
# Description: Installs the latest Docker Engine, Docker Compose, and 
#              configures the system for Atlassian deployments
#
# Usage: sudo ./install-docker.sh
################################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Print colored message
print_message() {
    local color=$1
    local message=$2
    echo -e "${color}${message}${NC}"
}

# Print section header
print_header() {
    echo ""
    print_message "$BLUE" "═══════════════════════════════════════════════════════════════"
    print_message "$BLUE" "$1"
    print_message "$BLUE" "═══════════════════════════════════════════════════════════════"
}

# Check if running as root
check_root() {
    if [ "$EUID" -ne 0 ]; then
        print_message "$RED" "Error: This script must be run as root (use sudo)"
        exit 1
    fi
}

# Detect Ubuntu version
detect_ubuntu_version() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        OS=$ID
        VERSION=$VERSION_ID
        
        if [ "$OS" != "ubuntu" ]; then
            print_message "$RED" "Error: This script is designed for Ubuntu only"
            print_message "$YELLOW" "Detected OS: $OS"
            exit 1
        fi
        
        print_message "$GREEN" "✓ Detected Ubuntu $VERSION"
    else
        print_message "$RED" "Error: Cannot detect OS version"
        exit 1
    fi
}

# Remove old Docker installations
remove_old_docker() {
    print_message "$YELLOW" "Removing old Docker installations (if any)..."
    
    apt-get remove -y docker docker-engine docker.io containerd runc 2>/dev/null || true
    
    print_message "$GREEN" "✓ Old Docker packages removed"
}

# Update system packages
update_system() {
    print_message "$YELLOW" "Updating system packages..."
    
    apt-get update -qq
    
    print_message "$GREEN" "✓ System packages updated"
}

# Install prerequisites
install_prerequisites() {
    print_message "$YELLOW" "Installing prerequisites..."
    
    apt-get install -y -qq \
        ca-certificates \
        curl \
        gnupg \
        lsb-release \
        apt-transport-https \
        software-properties-common \
        > /dev/null
    
    print_message "$GREEN" "✓ Prerequisites installed"
}

# Add Docker GPG key
add_docker_gpg_key() {
    print_message "$YELLOW" "Adding Docker's official GPG key..."
    
    install -m 0755 -d /etc/apt/keyrings
    rm -f /etc/apt/keyrings/docker.gpg
    
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
        gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    chmod a+r /etc/apt/keyrings/docker.gpg
    
    print_message "$GREEN" "✓ Docker GPG key added"
}

# Add Docker repository
add_docker_repository() {
    print_message "$YELLOW" "Adding Docker repository..."
    
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
      $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
    
    apt-get update -qq
    
    print_message "$GREEN" "✓ Docker repository added"
}

# Install Docker Engine
install_docker_engine() {
    print_message "$YELLOW" "Installing Docker Engine, CLI, and plugins..."
    
    apt-get install -y -qq \
        docker-ce \
        docker-ce-cli \
        containerd.io \
        docker-buildx-plugin \
        docker-compose-plugin \
        > /dev/null
    
    print_message "$GREEN" "✓ Docker installed successfully"
}

# Start Docker service
start_docker_service() {
    print_message "$YELLOW" "Starting Docker service..."
    
    systemctl start docker
    systemctl enable docker > /dev/null 2>&1
    
    print_message "$GREEN" "✓ Docker service started and enabled"
}

# Configure Docker daemon
configure_docker_daemon() {
    print_message "$YELLOW" "Configuring Docker daemon..."
    
    mkdir -p /etc/docker
    
    cat > /etc/docker/daemon.json <<EOF
{
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "10m",
    "max-file": "3"
  }
}
EOF
    
    systemctl restart docker
    
    print_message "$GREEN" "✓ Docker daemon configured"
}

# Configure Docker for non-root user
configure_docker_user() {
    print_message "$YELLOW" "Configuring Docker for non-root users..."
    
    ACTUAL_USER="${SUDO_USER:-$USER}"
    
    if [ "$ACTUAL_USER" != "root" ]; then
        usermod -aG docker "$ACTUAL_USER"
        
        print_message "$GREEN" "✓ User '$ACTUAL_USER' added to docker group"
        print_message "$YELLOW" "  Note: Log out and back in for group changes to take effect"
    fi
}

# Verify Docker installation
verify_docker_installation() {
    print_message "$YELLOW" "Verifying Docker installation..."
    
    DOCKER_VERSION=$(docker --version)
    COMPOSE_VERSION=$(docker compose version)
    
    print_message "$GREEN" "✓ $DOCKER_VERSION"
    print_message "$GREEN" "✓ $COMPOSE_VERSION"
    
    # Test Docker
    if docker run --rm hello-world > /dev/null 2>&1; then
        print_message "$GREEN" "✓ Docker is working correctly"
    else
        print_message "$YELLOW" "⚠ Warning: Docker test container failed"
    fi
}

# Create Docker network for Atlassian
create_atlassian_network() {
    print_message "$YELLOW" "Creating Docker network for Atlassian applications..."
    
    if docker network ls | grep -q "ronix-net"; then
        print_message "$YELLOW" "  Network 'ronix-net' already exists"
    else
        docker network create --driver bridge ronix-net > /dev/null
        print_message "$GREEN" "✓ Network 'ronix-net' created"
    fi
}

# Display summary
display_summary() {
    print_header "Installation Summary"
    
    echo ""
    docker version --format "Docker Engine: {{.Server.Version}}"
    docker compose version --short | sed 's/^/Docker Compose: /'
    echo ""
    
    print_message "$GREEN" "Docker Networks:"
    docker network ls --format "  - {{.Name}} ({{.Driver}})" | grep -E "ronix-net|bridge"
    
    echo ""
}

# Main installation flow
main() {
    print_header "Docker Installation Script for Ubuntu"
    
    check_root
    detect_ubuntu_version
    
    print_header "Installing Docker"
    
    remove_old_docker
    update_system
    install_prerequisites
    add_docker_gpg_key
    add_docker_repository
    install_docker_engine
    start_docker_service
    configure_docker_daemon
    configure_docker_user
    create_atlassian_network
    verify_docker_installation
    
    display_summary
    
    print_header "Installation Completed Successfully!"
    
    echo ""
    print_message "$YELLOW" "Next steps:"
    echo "  1. Log out and back in (or run: newgrp docker)"
    echo "  2. Test Docker: docker run hello-world"
    echo "  3. Deploy Atlassian applications using the setup script"
    echo ""
}

main "$@"
