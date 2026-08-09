#!/usr/bin/env bash
set -euo pipefail
echo "[INFO] Verifying AWS CLI installation..."
if ! command -v aws &>/dev/null; then
    echo "AWS CLI not detected. Install via: curl 'https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip' -o 'awscliv2.zip'"
else
    echo "AWS CLI version: $(aws --version)"
fi
