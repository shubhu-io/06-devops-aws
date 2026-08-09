#!/usr/bin/env bash
# ==============================================================================
# Script: eks-cluster.sh
# Description: Create/manage an AWS EKS cluster with node groups
# Usage: ./eks-cluster.sh [ACTION] [CLUSTER_NAME] [REGION]
#   ACTION: create | delete | kubeconfig | status
# ==============================================================================

set -euo pipefail

ACTION="${1:-create}"
CLUSTER_NAME="${2:-devops-eks-cluster}"
REGION="${3:-us-east-1}"
NODE_TYPE="${4:-t3.medium}"
NODE_COUNT="${5:-2}"
K8S_VERSION="1.29"
NODE_GROUP_NAME="${CLUSTER_NAME}-ng"

check_deps() {
  for cmd in aws eksctl kubectl; do
    if ! command -v "$cmd" &>/dev/null; then
      echo "[ERROR] '${cmd}' not installed. Please install it first."
      exit 1
    fi
  done
}

create_cluster() {
  echo "[INFO] Creating EKS Cluster: ${CLUSTER_NAME} in ${REGION}..."
  eksctl create cluster \
    --name "$CLUSTER_NAME" \
    --region "$REGION" \
    --version "$K8S_VERSION" \
    --nodegroup-name "$NODE_GROUP_NAME" \
    --node-type "$NODE_TYPE" \
    --nodes "$NODE_COUNT" \
    --nodes-min 1 \
    --nodes-max 4 \
    --managed \
    --with-oidc \
    --ssh-access=false \
    --tags "Environment=dev,ManagedBy=devops-aws"

  echo "[SUCCESS] EKS Cluster ${CLUSTER_NAME} is ready!"
  get_kubeconfig
}

get_kubeconfig() {
  echo "[INFO] Updating kubeconfig for cluster: ${CLUSTER_NAME}..."
  aws eks update-kubeconfig \
    --region "$REGION" \
    --name "$CLUSTER_NAME"
  echo "[SUCCESS] kubeconfig updated. Run: kubectl get nodes"
}

cluster_status() {
  echo "[INFO] Status of EKS Cluster: ${CLUSTER_NAME}..."
  aws eks describe-cluster \
    --region "$REGION" \
    --name "$CLUSTER_NAME" \
    --query "cluster.{Name:name,Status:status,Version:version,Endpoint:endpoint}" \
    --output table
  echo ""
  eksctl get nodegroup --cluster "$CLUSTER_NAME" --region "$REGION" 2>/dev/null || true
}

delete_cluster() {
  echo "[WARN] Deleting EKS Cluster: ${CLUSTER_NAME}..."
  read -rp "Are you sure? Type 'yes' to confirm: " CONFIRM
  if [ "$CONFIRM" = "yes" ]; then
    eksctl delete cluster --name "$CLUSTER_NAME" --region "$REGION"
    echo "[SUCCESS] Cluster ${CLUSTER_NAME} deleted."
  else
    echo "[ABORTED] Deletion cancelled."
  fi
}

check_deps

case "$ACTION" in
  create)     create_cluster ;;
  kubeconfig) get_kubeconfig ;;
  status)     cluster_status ;;
  delete)     delete_cluster ;;
  *)
    echo "Usage: $0 {create|kubeconfig|status|delete} [CLUSTER_NAME] [REGION]"
    exit 1
    ;;
esac
