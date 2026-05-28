#!/bin/bash
# Restore minecraft world from S3 backup
# Usage: sudo /opt/minecraft/restore.sh <backup-filename>
#        sudo /opt/minecraft/restore.sh --list
set -euo pipefail

NAMESPACE="minecraft"
S3_BUCKET="minecraft-backups-vojoh"
AWS_REGION="us-east-1"

if [ "${1:-}" = "--list" ]; then
  aws s3 ls "s3://${S3_BUCKET}/backups/" --human-readable --region "${AWS_REGION}"
  exit 0
fi

BACKUP_FILE="${1:?Usage: $0 <backup-filename> | --list}"
echo "Restoring from: ${BACKUP_FILE}"

# stop the server so it releases the volume
kubectl scale deployment minecraft -n "${NAMESPACE}" --replicas=0
kubectl wait --for=delete pod -l app=minecraft -n "${NAMESPACE}" --timeout=120s 2>/dev/null || true
sleep 5

PVC_PATH=$(find /var/lib/rancher/k3s/storage/ -maxdepth 1 -type d -name "pvc-*" 2>/dev/null | head -1)
if [ -z "${PVC_PATH}" ]; then
  echo "ERROR: couldn't find PVC storage path"
  exit 1
fi

aws s3 cp "s3://${S3_BUCKET}/backups/${BACKUP_FILE}" /tmp/restore.tar.gz --region "${AWS_REGION}"
rm -rf "${PVC_PATH}/world"
tar xzf /tmp/restore.tar.gz -C "${PVC_PATH}"
chown -R 1000:1000 "${PVC_PATH}"
rm -f /tmp/restore.tar.gz

# bring it back
kubectl scale deployment minecraft -n "${NAMESPACE}" --replicas=1
echo "Restore done, waiting for pod..."
kubectl wait --for=condition=Ready pod -l app=minecraft -n "${NAMESPACE}" --timeout=300s
