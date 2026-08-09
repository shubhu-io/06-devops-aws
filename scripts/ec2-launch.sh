#!/usr/bin/env bash
# ==============================================================================
# Script: ec2-launch.sh
# Description: Launch an EC2 instance with AMI lookup, key pair, SG, and tags
# Usage: ./ec2-launch.sh [INSTANCE_TYPE] [REGION] [KEY_NAME] [ENV]
# ==============================================================================

set -euo pipefail

INSTANCE_TYPE="${1:-t3.micro}"
REGION="${2:-us-east-1}"
KEY_NAME="${3:-devops-key}"
ENV="${4:-dev}"
AMI_ID=""
SG_NAME="devops-ec2-sg-${ENV}"
INSTANCE_NAME="devops-ec2-${ENV}-$(date +%Y%m%d%H%M%S)"

# ─── Check AWS CLI ─────────────────────────────────────────────────────────────
if ! command -v aws &>/dev/null; then
  echo "[ERROR] AWS CLI not found. Run ./setup.sh first."
  exit 1
fi

echo "[INFO] Fetching latest Amazon Linux 2023 AMI in region: ${REGION}..."
AMI_ID=$(aws ec2 describe-images \
  --region "$REGION" \
  --owners amazon \
  --filters \
    "Name=name,Values=al2023-ami-2023*-x86_64" \
    "Name=state,Values=available" \
  --query "sort_by(Images, &CreationDate)[-1].ImageId" \
  --output text)

echo "[INFO] Using AMI: ${AMI_ID}"

# ─── Create Security Group ────────────────────────────────────────────────────
VPC_ID=$(aws ec2 describe-vpcs \
  --region "$REGION" \
  --filters "Name=is-default,Values=true" \
  --query "Vpcs[0].VpcId" \
  --output text)

echo "[INFO] Default VPC: ${VPC_ID}"

SG_ID=$(aws ec2 create-security-group \
  --region "$REGION" \
  --group-name "$SG_NAME" \
  --description "DevOps EC2 Security Group (${ENV})" \
  --vpc-id "$VPC_ID" \
  --query "GroupId" \
  --output text 2>/dev/null || \
  aws ec2 describe-security-groups \
    --region "$REGION" \
    --filters "Name=group-name,Values=${SG_NAME}" \
    --query "SecurityGroups[0].GroupId" \
    --output text)

echo "[INFO] Security Group: ${SG_ID}"

# Allow SSH from any IP (restrict in prod)
aws ec2 authorize-security-group-ingress \
  --region "$REGION" \
  --group-id "$SG_ID" \
  --protocol tcp \
  --port 22 \
  --cidr "0.0.0.0/0" 2>/dev/null || true

aws ec2 authorize-security-group-ingress \
  --region "$REGION" \
  --group-id "$SG_ID" \
  --protocol tcp \
  --port 80 \
  --cidr "0.0.0.0/0" 2>/dev/null || true

# ─── Key Pair ─────────────────────────────────────────────────────────────────
if ! aws ec2 describe-key-pairs --region "$REGION" --key-names "$KEY_NAME" &>/dev/null; then
  echo "[INFO] Creating new key pair: ${KEY_NAME}..."
  aws ec2 create-key-pair \
    --region "$REGION" \
    --key-name "$KEY_NAME" \
    --query "KeyMaterial" \
    --output text > "${KEY_NAME}.pem"
  chmod 400 "${KEY_NAME}.pem"
  echo "[INFO] Key pair saved to ${KEY_NAME}.pem"
else
  echo "[INFO] Key pair ${KEY_NAME} already exists."
fi

# ─── Launch Instance ──────────────────────────────────────────────────────────
echo "[INFO] Launching EC2 instance: ${INSTANCE_NAME}..."
INSTANCE_ID=$(aws ec2 run-instances \
  --region "$REGION" \
  --image-id "$AMI_ID" \
  --count 1 \
  --instance-type "$INSTANCE_TYPE" \
  --key-name "$KEY_NAME" \
  --security-group-ids "$SG_ID" \
  --tag-specifications \
    "ResourceType=instance,Tags=[{Key=Name,Value=${INSTANCE_NAME}},{Key=Environment,Value=${ENV}},{Key=ManagedBy,Value=devops-aws}]" \
  --query "Instances[0].InstanceId" \
  --output text)

echo "[INFO] Instance launched: ${INSTANCE_ID}"
echo "[INFO] Waiting for instance to enter running state..."

aws ec2 wait instance-running \
  --region "$REGION" \
  --instance-ids "$INSTANCE_ID"

PUBLIC_IP=$(aws ec2 describe-instances \
  --region "$REGION" \
  --instance-ids "$INSTANCE_ID" \
  --query "Reservations[0].Instances[0].PublicIpAddress" \
  --output text)

echo ""
echo "════════════════════════════════════════════════════════"
echo "  ✅ EC2 Instance Ready!"
echo "  Instance ID : ${INSTANCE_ID}"
echo "  Public IP   : ${PUBLIC_IP}"
echo "  Region      : ${REGION}"
echo "  Type        : ${INSTANCE_TYPE}"
echo "  Connect:    ssh -i ${KEY_NAME}.pem ec2-user@${PUBLIC_IP}"
echo "════════════════════════════════════════════════════════"
