#!/bin/bash
# Runs on the EC2 server (sent by the deploy workflow through SSM).
# Usage: deploy.sh <image> <region> <log-group>
set -euo pipefail

IMAGE="$1"
REGION="$2"
LOG_GROUP="$3"
export HOME="${HOME:-/root}"
DIR=/opt/audience

mkdir -p "$DIR"
umask 077

# Create the database password once, on the server. It never goes to GitHub.
if [ ! -f "$DIR/db.env" ]; then
  PASSWORD=$(openssl rand -hex 24)
  printf 'POSTGRES_DB=company_db\nPOSTGRES_PASSWORD=%s\n' "$PASSWORD" > "$DIR/db.env"
  printf 'DB_HOST=audience-db\nDB_NAME=company_db\nDB_USER=postgres\nDB_PASSWORD=%s\n' "$PASSWORD" > "$DIR/app.env"
fi

aws ecr get-login-password --region "$REGION" |
  docker login --username AWS --password-stdin "${IMAGE%%/*}"
docker pull "$IMAGE"

docker network inspect audience >/dev/null 2>&1 || docker network create audience
if ! docker container inspect audience-db >/dev/null 2>&1; then
  docker run -d --name audience-db --network audience --restart unless-stopped \
    --env-file "$DIR/db.env" -v audience-pgdata:/var/lib/postgresql/data \
    postgres:16-alpine
fi
docker start audience-db >/dev/null

ready=false
for _ in $(seq 1 30); do
  if docker exec audience-db pg_isready -h 127.0.0.1 -U postgres -d company_db; then
    ready=true
    break
  fi
  sleep 2
done
[ "$ready" = true ] || { echo "Database did not become ready" >&2; exit 1; }

docker run --rm "$IMAGE" cat sql/schema.sql |
  docker exec -i audience-db psql -v ON_ERROR_STOP=1 -U postgres -d company_db

docker run --rm --network audience --env-file "$DIR/app.env" \
  --log-driver awslogs --log-opt "awslogs-region=$REGION" \
  --log-opt "awslogs-group=$LOG_GROUP" \
  "$IMAGE"

echo "$IMAGE" > "$DIR/current_image"
echo "Deployment succeeded: $IMAGE"
