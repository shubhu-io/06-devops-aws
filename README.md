# ☁️ devops-aws — AWS Cloud Infrastructure Execution Repository

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![CI](https://github.com/shubhu-io/devops-aws/actions/workflows/aws-ci.yml/badge.svg)](https://github.com/shubhu-io/devops-aws/actions/workflows/aws-ci.yml)
[![Learning Hub](https://img.shields.io/badge/DevOps-Learning%20Hub-blue.svg)](https://github.com/shubhu-io/devops-learning)

Production AWS Cloud infrastructure automation covering EC2, EKS, IAM, S3, RDS, CloudWatch, and VPC. All scripts are production-grade with full error handling and idempotency.

> 🚨 **Cost Alert**: Running cloud labs may incur AWS billing costs. Always run `./uninstall.sh` or terminate resources when finished!

---

## ⚡ Quick Start

```bash
git clone https://github.com/shubhu-io/devops-aws.git
cd devops-aws
chmod +x setup.sh
./setup.sh           # Installs AWS CLI v2 & configures credentials
aws configure        # Enter your Access Key, Secret Key, Region
```

---

## 📂 Repository Structure

```
devops-aws/
├── setup.sh                      # AWS CLI v2 installer & credential config
├── uninstall.sh                  # Remove AWS CLI & cleanup
├── credentials.example           # IAM credential template (DO NOT commit real keys)
└── scripts/
    ├── ec2_inventory.py          # List all EC2 instances (boto3)
    ├── ec2-launch.sh             # Launch EC2 with AMI lookup, SG, key pair, tags
    ├── iam-audit.sh              # IAM user audit: MFA, access keys, last login
    ├── eks-cluster.sh            # Create/manage EKS cluster (eksctl)
    ├── cloudwatch-alarm.sh       # Create CloudWatch alarms for EC2 metrics
    ├── rds-snapshot.sh           # RDS manual snapshot: create, list, restore
    ├── s3_backup.py              # Upload files to S3 with versioning
    └── setup-multi-cloud-clis.sh # Install AWS + GCP + Azure CLIs in one shot
```

---

## 🛠️ Scripts Reference

| Script | Description | Usage |
|--------|-------------|-------|
| `ec2_inventory.py` | List all EC2 instances via boto3 | `python scripts/ec2_inventory.py` |
| `ec2-launch.sh` | Launch EC2 instance with latest AMI | `./scripts/ec2-launch.sh t3.micro us-east-1` |
| `iam-audit.sh` | Audit IAM users for MFA & key age | `./scripts/iam-audit.sh` |
| `eks-cluster.sh` | Create/delete EKS cluster | `./scripts/eks-cluster.sh create my-cluster` |
| `cloudwatch-alarm.sh` | Create CPU/status alarms for EC2 | `./scripts/cloudwatch-alarm.sh i-0abc123 arn:aws:sns:...` |
| `rds-snapshot.sh` | Create/list/restore RDS snapshots | `./scripts/rds-snapshot.sh create my-db` |
| `s3_backup.py` | Backup files to S3 bucket | `python scripts/s3_backup.py ./backups my-bucket` |

---

## 🔒 Security Best Practices

- Use **IAM Roles** (EC2 instance profiles) instead of long-lived access keys
- Enable **MFA** on all IAM users — use `iam-audit.sh` to find non-compliant users
- **NEVER** commit `~/.aws/credentials` or actual keys to Git
- Use `credentials.example` as a template only

---

## 📚 Learning Hub

For AWS Well-Architected Framework, VPC design, IAM policies, and S3 storage class theory, visit the [DevOps Learning Hub](https://github.com/shubhu-io/devops-learning).

---

## 📄 License

Licensed under [MIT](LICENSE).
