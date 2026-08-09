#!/usr/bin/env bash
# ==============================================================================
# Script: cloudwatch-alarm.sh
# Description: Create CloudWatch alarms for EC2 CPU/disk/status monitoring
# Usage: ./cloudwatch-alarm.sh [INSTANCE_ID] [SNS_TOPIC_ARN] [REGION]
# ==============================================================================

set -euo pipefail

INSTANCE_ID="${1:-}"
SNS_ARN="${2:-}"
REGION="${3:-us-east-1}"

if [ -z "$INSTANCE_ID" ] || [ -z "$SNS_ARN" ]; then
  echo "Usage: $0 <INSTANCE_ID> <SNS_TOPIC_ARN> [REGION]"
  echo "Example: $0 i-0abc123def456 arn:aws:sns:us-east-1:123456789:alerts us-east-1"
  exit 1
fi

if ! command -v aws &>/dev/null; then
  echo "[ERROR] AWS CLI not found."; exit 1
fi

echo "[INFO] Creating CloudWatch Alarms for: ${INSTANCE_ID}"

# ─── CPU Utilization High ─────────────────────────────────────────────────────
aws cloudwatch put-metric-alarm \
  --alarm-name "${INSTANCE_ID}-CPUHigh" \
  --alarm-description "CPU > 80% for 5 mins" \
  --metric-name CPUUtilization \
  --namespace AWS/EC2 \
  --statistic Average \
  --period 300 \
  --evaluation-periods 2 \
  --threshold 80 \
  --comparison-operator GreaterThanThreshold \
  --dimensions "Name=InstanceId,Value=${INSTANCE_ID}" \
  --alarm-actions "$SNS_ARN" \
  --ok-actions "$SNS_ARN" \
  --region "$REGION"
echo "  ✅ CPU High alarm created"

# ─── CPU Credit Balance Low ───────────────────────────────────────────────────
aws cloudwatch put-metric-alarm \
  --alarm-name "${INSTANCE_ID}-CPUCreditLow" \
  --alarm-description "CPU Credit Balance < 10" \
  --metric-name CPUCreditBalance \
  --namespace AWS/EC2 \
  --statistic Average \
  --period 300 \
  --evaluation-periods 1 \
  --threshold 10 \
  --comparison-operator LessThanThreshold \
  --dimensions "Name=InstanceId,Value=${INSTANCE_ID}" \
  --alarm-actions "$SNS_ARN" \
  --region "$REGION" 2>/dev/null || true
echo "  ✅ CPU Credit alarm created (t-series only)"

# ─── Status Check Failed ──────────────────────────────────────────────────────
aws cloudwatch put-metric-alarm \
  --alarm-name "${INSTANCE_ID}-StatusCheckFailed" \
  --alarm-description "Instance status check failed" \
  --metric-name StatusCheckFailed \
  --namespace AWS/EC2 \
  --statistic Maximum \
  --period 60 \
  --evaluation-periods 2 \
  --threshold 1 \
  --comparison-operator GreaterThanOrEqualToThreshold \
  --dimensions "Name=InstanceId,Value=${INSTANCE_ID}" \
  --alarm-actions "$SNS_ARN" \
  --region "$REGION"
echo "  ✅ Status check alarm created"

# ─── Network In Low (potential outage) ───────────────────────────────────────
aws cloudwatch put-metric-alarm \
  --alarm-name "${INSTANCE_ID}-NetworkInLow" \
  --alarm-description "NetworkIn < 1KB for 5 mins (possible outage)" \
  --metric-name NetworkIn \
  --namespace AWS/EC2 \
  --statistic Average \
  --period 300 \
  --evaluation-periods 2 \
  --threshold 1000 \
  --comparison-operator LessThanThreshold \
  --dimensions "Name=InstanceId,Value=${INSTANCE_ID}" \
  --alarm-actions "$SNS_ARN" \
  --region "$REGION"
echo "  ✅ NetworkIn low alarm created"

echo ""
echo "[SUCCESS] All CloudWatch alarms created for instance: ${INSTANCE_ID}"
echo "[INFO]    View at: https://${REGION}.console.aws.amazon.com/cloudwatch/"
