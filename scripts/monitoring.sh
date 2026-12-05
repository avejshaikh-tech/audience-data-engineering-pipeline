#!/bin/bash
# Starts node-exporter, Prometheus, Alertmanager and Grafana as containers.
# The deploy workflow runs it on the EC2 server; CI runs it to test the setup.
# Usage: monitoring.sh <monitoring-dir> <region> [sns-topic-arn]
set -euo pipefail

SRC="$1"
REGION="$2"
TOPIC_ARN="${3:-}"
DIR=/opt/audience
NET=audience-monitoring

mkdir -p "$DIR"
rm -rf "$DIR/monitoring"
cp -r "$SRC" "$DIR/monitoring"

if [ -n "$TOPIC_ARN" ]; then
  sed -e "s|__TOPIC_ARN__|$TOPIC_ARN|" -e "s|__REGION__|$REGION|" \
    "$DIR/monitoring/alertmanager.sns.yml" > "$DIR/monitoring/alertmanager.yml"
else
  cp "$DIR/monitoring/alertmanager.local.yml" "$DIR/monitoring/alertmanager.yml"
fi
# The containers run as non-root users and must be able to read the config.
chmod -R a+rX "$DIR/monitoring"

# Create the Grafana password once, on the server. It is never printed.
if [ ! -f "$DIR/grafana.env" ]; then
  (umask 077 && printf 'GF_SECURITY_ADMIN_PASSWORD=%s\n' "$(openssl rand -hex 16)" > "$DIR/grafana.env")
fi

docker network inspect "$NET" >/dev/null 2>&1 || docker network create "$NET"
docker rm -f node-exporter alertmanager prometheus grafana >/dev/null 2>&1 || true

docker run -d --name node-exporter --network "$NET" --restart unless-stopped \
  --pid host -v /:/host:ro,rslave \
  prom/node-exporter:v1.13.1 --path.rootfs=/host

docker run -d --name alertmanager --network "$NET" --restart unless-stopped \
  -p 127.0.0.1:9093:9093 \
  -v "$DIR/monitoring/alertmanager.yml:/etc/alertmanager/alertmanager.yml:ro" \
  prom/alertmanager:v0.35.1

docker run -d --name prometheus --network "$NET" --restart unless-stopped \
  -p 127.0.0.1:9090:9090 \
  -v "$DIR/monitoring/prometheus.yml:/etc/prometheus/prometheus.yml:ro" \
  -v "$DIR/monitoring/alerts.yml:/etc/prometheus/alerts.yml:ro" \
  -v audience-promdata:/prometheus \
  prom/prometheus:v3.16.0

docker run -d --name grafana --network "$NET" --restart unless-stopped \
  -p 127.0.0.1:3000:3000 \
  --env-file "$DIR/grafana.env" -e "AWS_REGION=$REGION" \
  -v "$DIR/monitoring/grafana/provisioning:/etc/grafana/provisioning:ro" \
  -v "$DIR/monitoring/grafana/dashboards:/var/lib/grafana/dashboards:ro" \
  grafana/grafana:13.3.2

wait_for() {
  for _ in $(seq 1 60); do
    if curl -fsS "$2" >/dev/null 2>&1; then
      echo "$1 is ready"
      return 0
    fi
    sleep 3
  done
  echo "$1 did not become ready" >&2
  docker logs --tail 40 "$1" >&2
  return 1
}

wait_for alertmanager http://127.0.0.1:9093/-/ready
wait_for prometheus http://127.0.0.1:9090/-/ready
wait_for grafana http://127.0.0.1:3000/api/health
echo "Monitoring started"
