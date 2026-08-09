#!/usr/bin/env bash
# ==============================================================================
# Script: iam-audit.sh
# Description: Audit AWS IAM users — access keys, MFA, last login, policies
# Usage: ./iam-audit.sh [REGION]
# ==============================================================================

set -euo pipefail

REGION="${1:-us-east-1}"
REPORT_FILE="iam-audit-$(date +%Y%m%d-%H%M%S).txt"

if ! command -v aws &>/dev/null; then
  echo "[ERROR] AWS CLI not found. Run ./setup.sh first."; exit 1
fi

{
echo "═══════════════════════════════════════════════════════"
echo "  AWS IAM Security Audit Report"
echo "  Generated: $(date)"
echo "  Region   : ${REGION}"
echo "═══════════════════════════════════════════════════════"
echo ""

echo "── IAM Users ─────────────────────────────────────────"
USERS=$(aws iam list-users --query "Users[*].UserName" --output text 2>/dev/null)

for USER in $USERS; do
  echo ""
  echo "User: ${USER}"
  echo "  ARN       : $(aws iam get-user --user-name "$USER" --query "User.Arn" --output text)"
  echo "  Created   : $(aws iam get-user --user-name "$USER" --query "User.CreateDate" --output text)"
  
  # Last login
  LAST_USED=$(aws iam get-user --user-name "$USER" --query "User.PasswordLastUsed" --output text 2>/dev/null || echo "Never")
  echo "  Last Login: ${LAST_USED}"
  
  # MFA status
  MFA=$(aws iam list-mfa-devices --user-name "$USER" --query "MFADevices" --output text 2>/dev/null)
  if [ -z "$MFA" ]; then
    echo "  MFA       : ⚠️  NOT ENABLED"
  else
    echo "  MFA       : ✅ Enabled"
  fi
  
  # Access keys
  KEYS=$(aws iam list-access-keys --user-name "$USER" --query "AccessKeyMetadata[*].[AccessKeyId,Status,CreateDate]" --output text 2>/dev/null)
  if [ -n "$KEYS" ]; then
    echo "  Access Keys:"
    while IFS=$'\t' read -r KEY_ID STATUS CREATED; do
      echo "    - ${KEY_ID} | Status: ${STATUS} | Created: ${CREATED}"
    done <<< "$KEYS"
  else
    echo "  Access Keys: None"
  fi
  
  # Attached policies
  POLICIES=$(aws iam list-attached-user-policies --user-name "$USER" \
    --query "AttachedPolicies[*].PolicyName" --output text 2>/dev/null)
  if [ -n "$POLICIES" ]; then
    echo "  Policies  : ${POLICIES}"
  else
    # Check groups
    GROUPS=$(aws iam list-groups-for-user --user-name "$USER" \
      --query "Groups[*].GroupName" --output text 2>/dev/null)
    echo "  Groups    : ${GROUPS:-None}"
  fi
done

echo ""
echo "── IAM Roles with AdministratorAccess ────────────────"
aws iam list-entities-for-policy \
  --policy-arn "arn:aws:iam::aws:policy/AdministratorAccess" \
  --query "PolicyRoles[*].RoleName" \
  --output table 2>/dev/null || echo "  None found."

echo ""
echo "── Summary ───────────────────────────────────────────"
TOTAL_USERS=$(echo "$USERS" | wc -w | tr -d ' ')
echo "  Total IAM Users: ${TOTAL_USERS}"

} | tee "$REPORT_FILE"

echo ""
echo "[SUCCESS] Audit complete. Report saved to: ${REPORT_FILE}"
