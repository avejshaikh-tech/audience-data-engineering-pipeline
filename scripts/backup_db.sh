#!/bin/bash
# Back up the database container to a compressed file.
# Usage: backup_db.sh [container-name]
set -euo pipefail

CONTAINER="${1:-audience-db}"
mkdir -p backups
umask 077
FILE="backups/company_db_$(date +%Y%m%d_%H%M%S).sql.gz"

docker exec "$CONTAINER" pg_dump -U postgres company_db | gzip > "$FILE"
gzip -t "$FILE"
echo "Backup written: $FILE"
