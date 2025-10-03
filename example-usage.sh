#!/bin/bash
################################################################################
# Example Usage Script
# 
# This script demonstrates how to use the Atlassian setup automation
################################################################################

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║         Atlassian Setup Automation - Example             ║${NC}"
echo -e "${BLUE}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""

echo -e "${YELLOW}This script demonstrates the complete setup process${NC}"
echo ""

# Variables - CHANGE THESE TO YOUR VALUES
CONTAINER_NAME="jira"
APP_CODE="jira"
ORGANIZATION="MyCompany"
EMAIL="admin@example.com"
SERVER_ID="XXXX-XXXX-XXXX-XXXX"  # Get this from the application setup wizard
DOMAIN="jira.example.com"

echo -e "${GREEN}Configuration:${NC}"
echo "  Container:     ${CONTAINER_NAME}"
echo "  Application:   ${APP_CODE}"
echo "  Organization:  ${ORGANIZATION}"
echo "  Email:         ${EMAIL}"
echo "  Server ID:     ${SERVER_ID}"
echo "  Domain:        ${DOMAIN}"
echo ""

echo -e "${YELLOW}═══ Step 1: Install Docker ═══${NC}"
echo "Command: sudo ./install-docker.sh"
echo ""

echo -e "${YELLOW}═══ Step 2: Create Docker Network ═══${NC}"
echo "Command: docker network create --driver bridge ronix-net"
echo ""

echo -e "${YELLOW}═══ Step 3: Start Atlassian Container ═══${NC}"
echo "Command: docker-compose -f compose/jira-compose.yml up -d"
echo ""

echo -e "${YELLOW}═══ Step 4: Wait for Container to Start ═══${NC}"
echo "Command: docker logs jira -f"
echo "Wait until you see 'Server startup in XXX ms'"
echo ""

echo -e "${YELLOW}═══ Step 5: Access Setup Wizard ═══${NC}"
echo "Open browser: http://YOUR_SERVER_IP:8081"
echo "Go through setup and copy the Server ID"
echo ""

echo -e "${YELLOW}═══ Step 6: Run Atlassian Setup Script ═══${NC}"
echo "Command:"
echo ""
echo "sudo ./setup-atlassian.sh \\"
echo "    --container ${CONTAINER_NAME} \\"
echo "    --app ${APP_CODE} \\"
echo "    --organization \"${ORGANIZATION}\" \\"
echo "    --email ${EMAIL} \\"
echo "    --serverid ${SERVER_ID} \\"
echo "    --domain ${DOMAIN}"
echo ""

echo -e "${YELLOW}═══ Step 7: Apply License ═══${NC}"
echo "1. Copy the license key from script output"
echo "2. Paste it into the application setup wizard"
echo "3. Complete the setup"
echo ""

echo -e "${YELLOW}═══ Step 8: Access Application ═══${NC}"
echo "Open browser: https://${DOMAIN}"
echo ""

echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}Ready to start? Edit this script with your values and run!${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
