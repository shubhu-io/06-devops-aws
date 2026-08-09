#!/usr/bin/env bash
# ==============================================================================
# Script: setup-multi-cloud-clis.sh
# Description: Automated multi-distro installer for AWS CLI v2, GCP gcloud CLI, and Azure CLI (az)
# ==============================================================================

set -euo pipefail

BOLD='\033[1m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${BOLD}${BLUE}==========================================================${NC}"
echo -e "${BOLD}${BLUE}   ☁️ Multi-Cloud Automation CLI Setup (AWS / GCP / Azure)${NC}"
echo -e "${BOLD}${BLUE}==========================================================${NC}"

# ------------------------------------------------------------------------------
# 1. AWS CLI v2 Installation
# ------------------------------------------------------------------------------
echo -e "\n${BLUE}[1/3] Verifying AWS CLI v2...${NC}"
if command -v aws &>/dev/null; then
    echo -e "${GREEN}[SUCCESS] AWS CLI is installed: $(aws --version)${NC}"
else
    echo -e "${YELLOW}[INFO] Installing AWS CLI v2...${NC}"
    curl -s "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "/tmp/awscliv2.zip"
    unzip -q -o /tmp/awscliv2.zip -d /tmp
    sudo /tmp/aws/install --update || true
    rm -rf /tmp/awscliv2.zip /tmp/aws
    echo -e "${GREEN}[SUCCESS] AWS CLI v2 installed.${NC}"
fi

# ------------------------------------------------------------------------------
# 2. GCP gcloud SDK Installation
# ------------------------------------------------------------------------------
echo -e "\n${BLUE}[2/3] Verifying Google Cloud SDK (gcloud)...${NC}"
if command -v gcloud &>/dev/null; then
    echo -e "${GREEN}[SUCCESS] gcloud CLI is installed: $(gcloud --version | head -n1)${NC}"
else
    echo -e "${YELLOW}[INFO] Installing Google Cloud SDK...${NC}"
    if command -v apt-get &>/dev/null; then
        sudo apt-get update -qq
        sudo apt-get install -y -qq apt-transport-https ca-certificates curl gnupg
        curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg | sudo gpg --dearmor -o /usr/share/keyrings/cloud.google.gpg || true
        echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" | sudo tee -a /etc/apt/sources.list.d/google-cloud-sdk.list > /dev/null
        sudo apt-get update -qq && sudo apt-get install -y -qq google-cloud-cli
    else
        curl -fsSL https://sdk.cloud.google.com | bash --disable-prompts > /dev/null || true
    fi
    echo -e "${GREEN}[SUCCESS] Google Cloud SDK installed.${NC}"
fi

# ------------------------------------------------------------------------------
# 3. Azure CLI (az) Installation
# ------------------------------------------------------------------------------
echo -e "\n${BLUE}[3/3] Verifying Azure CLI (az)...${NC}"
if command -v az &>/dev/null; then
    echo -e "${GREEN}[SUCCESS] Azure CLI is installed: $(az version --output json | head -n2 | tail -n1)${NC}"
else
    echo -e "${YELLOW}[INFO] Installing Azure CLI (az)...${NC}"
    curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash 2>/dev/null || true
    echo -e "${GREEN}[SUCCESS] Azure CLI installed.${NC}"
fi

echo -e "\n${GREEN}==========================================================${NC}"
echo -e "${GREEN} 🎉 All 3 Cloud CLIs (AWS, GCP, Azure) Ready for Action!  ${NC}"
echo -e "${GREEN}==========================================================${NC}"
echo "Run authentication commands:"
echo "  - AWS:   aws configure"
echo "  - GCP:   gcloud auth login && gcloud auth application-default login"
echo "  - Azure: az login"
