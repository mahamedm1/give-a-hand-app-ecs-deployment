#!/usr/bin/env bash
# Waits until ECS pauses the newest deployment, then saves the IDs needed to answer it
set -euo pipefail

for attempt in $(seq 1 60); do
  DEPLOYMENT=$(aws ecs list-service-deployments \
    --cluster give-a-hand-cluster --service give-a-hand-service \
    --query 'sort_by(serviceDeployments, &createdAt)[-1].serviceDeploymentArn' --output text)

  read -r STATUS HOOK <<< "$(aws ecs describe-service-deployments \
    --service-deployment-arns "$DEPLOYMENT" \
    --query 'serviceDeployments[0].[status, lifecycleHookDetails[?status==`AWAITING_ACTION`] | [0].hookId]' \
    --output text)"

  echo "Attempt $attempt: status=$STATUS hook=$HOOK"

  if [ "$HOOK" != "None" ]; then
    echo "deployment=$DEPLOYMENT" >> "$GITHUB_OUTPUT"
    echo "hook=$HOOK" >> "$GITHUB_OUTPUT"
    exit 0
  fi

  case "$STATUS" in
    PENDING|IN_PROGRESS) sleep 10 ;;
    SUCCESSFUL) echo "Finished without pausing"; exit 0 ;;
    *) echo "Deployment did not reach the pause"; exit 1 ;;
  esac
done

echo "Timed out waiting for the pause"
exit 1
