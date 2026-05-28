#!/bin/bash
# Backup minecraft world to S3
# Usage: sudo /opt/minecraft/backup.sh
set -euo pipefail

NAMESPACE="minecraft"
S3_BUCKET="minecraft-backups-vojoh"
AWS_REGION="us-east-1"
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
BACKUP_FILE="world-backup-${TIMESTAMP}.tar.gz"

echo "Starting backup..."

POD=$(kubectl get pods -n "${NAMESPACE}" -l app=minecraft -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || true)

# flush to disk
if [ -n "${POD}" ]; then
  kubectl exec -n "${NAMESPACE}" "${POD}" -- rcon-cli save-all 2>/dev/null || true
  sleep 2
fi

PVC_PATH=$(find /var/lib/rancher/k3s/storage/ -maxdepth 2 -name "world" -type d 2>/dev/null | head -1)
if [ -z "${PVC_PATH}" ]; then
  echo "ERROR: couldn't find world directory"
  exit 1
fi

tar czf "/tmp/${BACKUP_FILE}" -C "$(dirname "${PVC_PATH}")" world
aws s3 cp "/tmp/${BACKUP_FILE}" "s3://${S3_BUCKET}/backups/${BACKUP_FILE}" --region "${AWS_REGION}"
aws s3 ls "s3://${S3_BUCKET}/backups/${BACKUP_FILE}" --region "${AWS_REGION}"
rm -f "/tmp/${BACKUP_FILE}"
echo "Backup done: ${BACKUP_FILE}"
