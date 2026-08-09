#!/usr/bin/env bash
# ==============================================================================
# Script: rds-snapshot.sh
# Description: Create, list, and restore RDS manual snapshots
# Usage: ./rds-snapshot.sh [ACTION] [DB_IDENTIFIER] [REGION]
#   ACTION: create | list | restore | delete
# ==============================================================================

set -euo pipefail

ACTION="${1:-create}"
DB_IDENTIFIER="${2:-}"
REGION="${3:-us-east-1}"
SNAPSHOT_ID="${DB_IDENTIFIER}-snapshot-$(date +%Y%m%d-%H%M%S)"

if [ -z "$DB_IDENTIFIER" ]; then
  echo "Usage: $0 {create|list|restore|delete} <DB_IDENTIFIER> [REGION]"
  exit 1
fi

if ! command -v aws &>/dev/null; then
  echo "[ERROR] AWS CLI not found."; exit 1
fi

create_snapshot() {
  echo "[INFO] Creating RDS snapshot: ${SNAPSHOT_ID}..."
  aws rds create-db-snapshot \
    --db-instance-identifier "$DB_IDENTIFIER" \
    --db-snapshot-identifier "$SNAPSHOT_ID" \
    --region "$REGION" \
    --tags "Key=ManagedBy,Value=devops-aws" "Key=Automated,Value=true"

  echo "[INFO] Waiting for snapshot to complete (this may take several minutes)..."
  aws rds wait db-snapshot-completed \
    --db-snapshot-identifier "$SNAPSHOT_ID" \
    --region "$REGION"

  SNAP_ARN=$(aws rds describe-db-snapshots \
    --db-snapshot-identifier "$SNAPSHOT_ID" \
    --region "$REGION" \
    --query "DBSnapshots[0].DBSnapshotArn" \
    --output text)

  echo ""
  echo "[SUCCESS] Snapshot Created!"
  echo "  ID : ${SNAPSHOT_ID}"
  echo "  ARN: ${SNAP_ARN}"
}

list_snapshots() {
  echo "[INFO] Listing RDS snapshots for: ${DB_IDENTIFIER}..."
  aws rds describe-db-snapshots \
    --db-instance-identifier "$DB_IDENTIFIER" \
    --region "$REGION" \
    --query "DBSnapshots[*].{ID:DBSnapshotIdentifier,Status:Status,Created:SnapshotCreateTime,Engine:Engine,Size:AllocatedStorage}" \
    --output table
}

restore_snapshot() {
  RESTORE_SNAP="${4:-}"
  if [ -z "$RESTORE_SNAP" ]; then
    echo "Provide snapshot ID as 4th arg: $0 restore <DB_ID> <REGION> <SNAPSHOT_ID>"
    exit 1
  fi
  NEW_DB_ID="${DB_IDENTIFIER}-restored-$(date +%Y%m%d%H%M%S)"
  echo "[INFO] Restoring ${RESTORE_SNAP} to new instance: ${NEW_DB_ID}..."
  aws rds restore-db-instance-from-db-snapshot \
    --db-instance-identifier "$NEW_DB_ID" \
    --db-snapshot-identifier "$RESTORE_SNAP" \
    --region "$REGION"
  echo "[SUCCESS] Restore initiated. New DB: ${NEW_DB_ID}"
}

delete_snapshot() {
  SNAP_TO_DEL="${4:-}"
  if [ -z "$SNAP_TO_DEL" ]; then
    echo "Provide snapshot ID as 4th arg: $0 delete <DB_ID> <REGION> <SNAPSHOT_ID>"
    exit 1
  fi
  echo "[WARN] Deleting snapshot: ${SNAP_TO_DEL}..."
  aws rds delete-db-snapshot \
    --db-snapshot-identifier "$SNAP_TO_DEL" \
    --region "$REGION"
  echo "[SUCCESS] Snapshot ${SNAP_TO_DEL} deleted."
}

case "$ACTION" in
  create)  create_snapshot ;;
  list)    list_snapshots ;;
  restore) restore_snapshot "$@" ;;
  delete)  delete_snapshot "$@" ;;
  *)
    echo "Usage: $0 {create|list|restore|delete} <DB_IDENTIFIER> [REGION]"
    exit 1
    ;;
esac
