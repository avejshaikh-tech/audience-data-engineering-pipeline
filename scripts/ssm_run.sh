#!/bin/bash
# Run shell commands on the EC2 server through SSM, wait, and print the output.
# Used by the maintenance workflow, so no SSH port is needed.
# Usage: ssm_run.sh <instance-id> <parameters-json>
set -euo pipefail

INSTANCE_ID="$1"
PARAMS="$2"

ID=$(aws ssm send-command --instance-ids "$INSTANCE_ID" \
  --document-name AWS-RunShellScript --timeout-seconds 1800 \
  --parameters "$PARAMS" --query Command.CommandId --output text)

STATUS=Pending
for _ in $(seq 1 120); do
  sleep 10
  STATUS=$(aws ssm get-command-invocation --command-id "$ID" \
    --instance-id "$INSTANCE_ID" --query Status --output text 2>/dev/null || echo Pending)
  case "$STATUS" in Pending|InProgress|Delayed) ;; *) break ;; esac
done

aws ssm get-command-invocation --command-id "$ID" --instance-id "$INSTANCE_ID" \
  --query '[StandardOutputContent, StandardErrorContent]' --output text
echo "Status: $STATUS"
test "$STATUS" = "Success"
