#!/bin/bash
# Exit with an error when a file system is fuller than the limit.
# Usage: disk_alert.sh [limit-percent] [path]
set -euo pipefail

LIMIT="${1:-80}"
TARGET="${2:-/}"
USED=$(df --output=pcent "$TARGET" | tail -1 | tr -dc '0-9')

if [ "$USED" -ge "$LIMIT" ]; then
  echo "ALERT: $TARGET is ${USED}% full (limit ${LIMIT}%)"
  exit 1
fi
echo "OK: $TARGET is ${USED}% full"
