# Infrastructure

Terraform for everything that runs the app. The pipeline applies it, and **Destroy** removes it.

| Module | What it creates |
| --- | --- |
| [`vpc`](modules/vpc) | VPC, two public and two private subnets, internet gateway, NAT gateway, routes |
| [`security_groups`](modules/security_groups) | ALB: 80, 443 and 8443 from the internet. Tasks: port 80 from the ALB only |
| [`acm`](modules/acm) | TLS certificate for the domain |
| [`alb`](modules/alb) | Load balancer, target groups a and b, the 80, 443 and 8443 listeners, DNS record |
| [`iam`](modules/iam) | One role for tasks to start, one for ECS to change load balancer rules |
| [`ecs`](modules/ecs) | Cluster, task definition, logs, and the service with its blue-green settings |
| [`monitoring`](modules/monitoring) | The load balancer error alarm |

## How blue-green is set up

| Setting | Where | What it does |
| --- | --- | --- |
| `strategy = "BLUE_GREEN"` | `ecs` | ECS starts the new version beside the old one |
| `lifecycle_hook` | `ecs` | Pauses before users move. No answer in 15 minutes means roll back |
| `bake_time_in_minutes = 7` | `ecs` | Keeps the old version for 7 minutes after users move |
| `alarms` | `ecs` | Rolls back if the alarm goes off during a release |
| Listener rule on 443 | `alb` | Sends users to group a or b |
| Listener rule on 8443 | `alb` | Sends the smoke test to the new version |

Groups a and b swap jobs after each successful release. ECS changes the rules, so Terraform is told to ignore them after creating them.

## infra/ and bootstrap/

| | `infra/` | `bootstrap/` |
| --- | --- | --- |
| Holds | Everything in the table above | State bucket, ECR, OIDC role, DNS zone, alert topic |
| Applied by | The pipeline | Me, by hand |
| Destroyed when not in use | Yes | No |
| State | S3, with locking | On my machine |

`infra/` looks up the image repository and alert topic by name, so `bootstrap/` has to be applied first.

`terraform.tfvars` is committed here because the pipeline needs it, and it holds no secrets. The one in `bootstrap/` isn't committed.

Reasons for these choices are in [docs/architecture-decisions.md](../docs/architecture-decisions.md).
