#!/bin/bash

ETCD_ENDPOINTS="https://127.0.0.1:2379"
BACKUP_DIR="/var/backups/etcd"
BACKUP_RETENTION=5
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="etcd_backup_${DATE}.db"

CACERT="/etc/ssl/etcd/ssl/ca.pem"
CERT="/etc/ssl/etcd/ssl/member-kube-v3a-17-1-rmxgh.pem"
KEY="/etc/ssl/etcd/ssl/member-kube-v3a-17-1-rmxgh-key.pem"

mkdir -p ${BACKUP_DIR}

echo "$(date): Starting etcd backup to ${BACKUP_DIR}/${BACKUP_NAME}" >> /var/log/etcd-backup.log


if ETCDCTL_API=3 etcdctl \
    --endpoints=${ETCD_ENDPOINTS} \
    --cacert=${CACERT} \
    --cert=${CERT} \
    --key=${KEY} \
    snapshot save ${BACKUP_DIR}/${BACKUP_NAME}; then
    
    echo "$(date): Backup completed successfully: ${BACKUP_NAME}" >> /var/log/etcd-backup.log
    
    if ETCDCTL_API=3 etcdctl \
        --cacert=${CACERT} \
        --cert=${CERT} \
        --key=${KEY} \
        snapshot status ${BACKUP_DIR}/${BACKUP_NAME}; then
        
        echo "$(date): Backup validation successful" >> /var/log/etcd-backup.log
    else
        echo "$(date): ERROR: Backup validation failed" >> /var/log/etcd-backup.log
        exit 1
    fi
    
else
    echo "$(date): ERROR: Backup failed" >> /var/log/etcd-backup.log
    exit 1
fi

cd ${BACKUP_DIR}
BACKUP_COUNT=$(ls -1 etcd_backup_*.db 2>/dev/null | wc -l)

if [ ${BACKUP_COUNT} -gt ${BACKUP_RETENTION} ]; then
    FILES_TO_DELETE=$((BACKUP_COUNT - BACKUP_RETENTION))
    ls -1t etcd_backup_*.db | tail -${FILES_TO_DELETE} | while read file; do
        rm -f "$file"
        echo "$(date): Deleted old backup: $file" >> /var/log/etcd-backup.log
    done
fi

echo "$(date): Backup rotation completed. Current backups: $(ls -1 etcd_backup_*.db 2>/dev/null | wc -l)" >> /var/log/etcd-backup.log