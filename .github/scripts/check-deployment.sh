#!/usr/bin/env bash
# Waits until ECS finishes our deployment, then fails if the new version did not go live
set -euo pipefail

for attempt in $(seq 1 120); do
  STATUS=$(aws ecs describe-service-deployments --service-deployment-arns "$DEPLOYMENT" \
    --query 'serviceDeployments[0].status' --output text)
  echo "Attempt $attempt: status=$STATUS"

  case "$STATUS" in
    SUCCESSFUL) echo "The new version is live"; exit 0 ;;
    PENDING|IN_PROGRESS|*_REQUESTED|ROLLBACK_IN_PROGRESS) sleep 10 ;;
    *) echo "The new version is NOT live"; exit 1 ;;
  esac
done

echo "Timed out waiting for the deployment to finish"
exit 1
