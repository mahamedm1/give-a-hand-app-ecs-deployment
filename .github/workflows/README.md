# Workflows

| Workflow | Runs when | What it does |
| --- | --- | --- |
| [`app-ci.yml`](app-ci.yml) | `app/` changes | Lint, Docker build, Trivy scan |
| [`infra-ci.yml`](infra-ci.yml) | `infra/` or `bootstrap/` changes | `fmt`, `validate`, TFLint, Checkov |
| [`deploy.yml`](deploy.yml) | `main` changes in `app/`, `infra/`, `smoke/` or `deploy.yml`, or by hand | Releases a new version |
| [`rollback.yml`](rollback.yml) | By hand. Type `rollback` and give a commit SHA | Puts an earlier image back |
| [`destroy.yml`](destroy.yml) | By hand. Type `destroy` | Removes everything in `infra/` |

Deploy, Rollback and Destroy share one queue, so two of them can't change AWS at the same time.

## Deploy

```mermaid
flowchart TD
  A[Build and scan the image] --> B[Push to ECR]
  B --> C[terraform apply]
  C --> D[ECS starts the new version and pauses]
  D --> E{Smoke test on 8443}
  E -->|Fails| F[Reject: users never moved]
  E -->|Passes| G[Approve: all users move at once]
  G --> H{Alarm during the 7-minute bake time?}
  H -->|Yes| I[ECS moves users back, pipeline goes red]
  H -->|No| J[Old version removed, pipeline goes green]
```

## Rollback

Rollback uses an image that's already in ECR, so there's nothing to build. It checks that the image exists before changing anything, then follows the same path through Terraform and ECS. It approves the pause without a smoke test, because that image has been live before.

It also rebuilds the whole environment if it has been destroyed.

## Destroy

Removes everything in `infra/`, so nothing is billed while the app isn't needed. It takes about 4 minutes and only runs if you type `destroy`.

| Removed | Kept |
| --- | --- |
| Load balancer, NAT gateway, ECS, VPC, certificate, alarm | State bucket, images in ECR, OIDC role, DNS zone, alert topic and email subscription |

What's kept lives in `bootstrap/`, which this workflow never touches. To bring the app back, run **Deploy**, or run **Rollback** with the SHA of an image that's still in ECR.

## Scripts

### [`wait-for-pause.sh`](../scripts/wait-for-pause.sh)

Finds our deployment and waits for ECS to pause it.

1. Gets the newest deployment.
2. Checks that it's running our image. If it isn't, ours hasn't started yet, so it waits 10 seconds and looks again.
3. Once ECS pauses, saves the deployment and hook IDs for the approve or reject step.

Step 2 is there because the script once read the previous deployment and stopped Rollback from working. [The full story](../../docs/testing.md#rollback)

### [`check-deployment.sh`](../scripts/check-deployment.sh)

Waits for ECS to finish, then decides if the run is green or red.

| ECS says | The script |
| --- | --- |
| `SUCCESSFUL` | Passes |
| Still in progress | Waits 10 seconds and checks again, for up to about 20 minutes |
| Anything else, such as `ROLLBACK_SUCCESSFUL` | Fails |

It was added because the pipeline went green after ECS had rolled a release back. [The full story](../../docs/testing.md#two-weak-spots-it-showed)
