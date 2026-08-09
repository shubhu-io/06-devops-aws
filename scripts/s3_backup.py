#!/usr/bin/env python3
"""
Script: s3_backup.py
Purpose: Upload directory tarball directly to AWS S3 bucket using boto3
"""
import os
import sys

def upload_to_s3(file_name, bucket, object_name=None):
    if object_name is None:
        object_name = os.path.basename(file_name)
    try:
        import boto3
        s3_client = boto3.client('s3')
        s3_client.upload_file(file_name, bucket, object_name)
        print(f"[SUCCESS] Uploaded {file_name} to s3://{bucket}/{object_name}")
        return True
    except ImportError:
        print("[WARN] boto3 SDK missing. Install via pip install boto3.")
        return False
    except Exception as e:
        print(f"[FAILED] S3 upload error: {e}")
        return False

if __name__ == "__main__":
    if len(sys.argv) < 3:
        print("Usage: python3 s3_backup.py <file_path> <s3_bucket_name>")
        sys.exit(1)
    upload_to_s3(sys.argv[1], sys.argv[2])
