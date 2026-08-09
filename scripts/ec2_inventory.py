#!/usr/bin/env python3
"""
Script: ec2_inventory.py
Purpose: Query active AWS EC2 instances across regions using boto3
"""
import sys

def list_instances():
    try:
        import boto3
        ec2 = boto3.client("ec2")
        response = ec2.describe_instances()
        print("=== AWS EC2 Instance Inventory ===")
        for reservation in response.get("Reservations", []):
            for instance in reservation.get("Instances", []):
                instance_id = instance.get("InstanceId")
                state = instance.get("State", {}).get("Name")
                ip = instance.get("PublicIpAddress", "N/A")
                print(f"ID: {instance_id} | State: {state} | Public IP: {ip}")
    except ImportError:
        print("[WARN] boto3 SDK not installed. Run: pip install boto3")
    except Exception as e:
        print(f"[ERROR] Unable to fetch EC2 instances: {e}")

if __name__ == "__main__":
    list_instances()
