# Give a Hand on AWS ECS Fargate

**A community task-swapping app on AWS, with releases that roll themselves back when they break.**

![Terraform](https://img.shields.io/badge/IaC-Terraform-7B42BC)
![ECS](https://img.shields.io/badge/Compute-ECS%20Fargate-FF9900)
![Docker](https://img.shields.io/badge/Container-Docker-2496ED)
![GitHub Actions](https://img.shields.io/badge/CI%2FCD-GitHub%20Actions-2088FF)
![OIDC](https://img.shields.io/badge/Auth-OIDC-181717)
![Trivy](https://img.shields.io/badge/Scan-Trivy-1904DA)
![Checkov](https://img.shields.io/badge/Scan-Checkov-4C1)

[Screenshots](#screenshots) · [Architecture](#architecture) · [Decisions](#design-decisions) · [Pipeline](#cicd) · [Testing](#testing) · [Security](#security) · [Cost](#cost) · [Run it](#getting-started)

Give a Hand is a community app where people post small tasks they need help with and swap skills with others nearby. This repo runs it on AWS ECS Fargate, built with Terraform and shipped by GitHub Actions.



https://github.com/user-attachments/assets/444d6d1b-2343-4247-95ff-c8c8e1ba2c88



- **Bad releases roll back by themselves.** In a crash test, users were back on the good version about 3½ minutes after the first error.
- **Checked before users see it.** Each release is smoke tested on a separate port, then users are moved over.
- **New releases reach users in about 4½ minutes**, then AWS watches them for 7 more before removing the old version.
- **No AWS keys stored in GitHub.** GitHub Actions logs in with OIDC.
- **The whole environment comes back in about 6½ minutes after being destroyed.** Everything is in Terraform, so it only runs when it's needed.

**Live:** [app.giveahand.uk](https://app.giveahand.uk) (only while deployed)

## Screenshots

| The app | A deploy: test, approve, check |
|:---:|:---:|
| ![Homepage](screenshots/homepage.png) | ![Deploy steps](screenshots/deploy-success.png) |

**A crashing release, rolled back automatically**

| Users on the broken version | Moved back to the good one |
|:---:|:---:|
| ![443 sending users to group a](screenshots/443-on-crash-version.png) | ![443 sending users back to group b](screenshots/443-back-on-good-version.png) |

| The alarm email | Rollback, rebuilding from nothing |
|:---:|:---:|
| ![Alarm email](screenshots/sns-notif.png) | ![Rollback steps](screenshots/rollback-success.png) |
## Why ECS Fargate

The app is a static React build, so Vercel or Netlify could host it for free. But they hide the parts I wanted to learn: networking, load balancing, IAM, DNS and TLS.

Fargate runs containers without me managing servers, while I still control all of those. EC2 would mean patching instances, and EKS is overkill for one service.
Give a Hand is a community app where people post small tasks they need help with and swap skills with others nearby. It has chat, reviews and community groups, with Supabase for auth and data.

## Architecture

![Architecture diagram](screenshots/Architecture%20Diagram.drawio.svg)

- The ALB is the only public entry point. Two tasks run in private subnets, one in each availability zone.
- HTTPS ends at the ALB (ACM certificate). Port 80 only redirects to HTTPS.
- Tasks pull images and send logs through a single NAT gateway.
- Route 53 points `app.giveahand.uk` at the ALB. The domain is registered on Cloudflare, which delegates DNS to Route 53.

## Design Decisions

| Area | Choice | Alternative | Why | Trade-off |
|---|---|---|---|---|
| Compute | ECS Fargate | EC2, EKS | No servers to patch | Costs more than EC2 for always-on tasks |
| Networking | Tasks in private subnets | Public subnets | Tasks aren't reachable from the internet | Needs a NAT gateway |
| Tasks | 2 Fargate tasks | 1 task | One task per AZ, so the app stays up if a task or an AZ fails | Doubles the Fargate cost |
| NAT | One NAT gateway | One per AZ | Halves the biggest cost | If that AZ fails, outbound traffic stops |
| State | S3 with native locking | DynamoDB locking | Simpler, one service | Needs Terraform 1.10+ |
| Bootstrap | Separate folder for state bucket, ECR, OIDC role, DNS zone | Everything in `infra/` | Destroying infra keeps images and DNS | One extra manual `apply` |
| CI auth | GitHub OIDC | Access keys in secrets | No long-lived keys | More setup |
| Image tags | Commit SHA, immutable | `latest` | Every deploy traces to a commit | More tags (lifecycle policy keeps 10) |
| Modules | One module per area (vpc, alb, ecs, iam, acm, security_groups) | One big file, or a module per resource | Easy to find things, still readable | More files to wire together |

## CI/CD

| Workflow | Trigger | What it does |
|---|---|---|
| `app-ci.yml` | Push / PR changing `app/` | Lint, Docker build, Trivy scan |
| `infra-ci.yml` | Push / PR changing `infra/` or `bootstrap/` | `fmt`, `validate`, TFLint, Checkov |
| `deploy.yml` | Merge to `main`, or manual | Build → scan → push to ECR → `terraform apply` → `/health` check |
| `destroy.yml` | Manual only, must type `destroy` | `terraform destroy` on `infra/` |

The CI workflows only check. Deploy is the only one that changes AWS.

```
commit SHA
    ↓
docker build → Trivy scan
    ↓
ECR :<sha>
    ↓
terraform plan → apply (-var image_tag=<sha>)
    ↓
ECS rolling deploy
    ↓
curl https://app.giveahand.uk/health
```

Trivy runs in both CI and deploy. CI catches problems before merging. Deploy scans the exact image going to ECR, so a vulnerability published after CI passed still gets caught, and infra-only changes (which skip App CI) are scanned too.

## Security

- GitHub Actions logs in with OIDC. The role only trusts this repo's `main` branch.
- Trivy blocks images with HIGH or CRITICAL fixable vulnerabilities.
- Checkov and TFLint run on every Terraform change. Skipped checks have a reason next to them.
- pre-commit runs `fmt`, `validate`, TFLint and private key detection before each commit.
- State bucket: encrypted, versioned, public access blocked, `prevent_destroy`.
- ECS tasks only accept traffic from the ALB security group.
- ALB uses a TLS 1.2+ policy and drops invalid headers.
- Every taggable resource has a `Name` tag, so it's easy to identify in the console.

## Monitoring

- Container logs go to CloudWatch Logs, kept for 7 days.
- Container Insights is on for CPU and memory per task.
- The ALB health-checks `/health` on each task and replaces unhealthy ones.
- Deploy fails if `/health` doesn't return 200 after `apply`.

## Cost

Rough cost if left running 24/7 (eu-west-2):

| Resource | ~Monthly |
|---|---|
| NAT gateway | $35 |
| ALB | $22 |
| Fargate (0.25 vCPU / 0.5 GB, 2 tasks) | $20 |
| Public IPv4 addresses | $11 |
| Other (logs, Route 53, ECR, S3) | $3 |
| **Total** | **~$90** |

Infra is destroyed when not in use (`destroy.yml`). Bootstrap stays up for pennies.

## Screenshots

| | |
|---|---|
| Deploy pipeline | ![Deploy](screenshots/deploy-success.png) |
| Terraform apply | ![Apply](screenshots/terraform-apply.png) |
| Infra CI | ![Infra CI](screenshots/Infra-CI%20.png) |
| App live | ![App](screenshots/homepage.png) |
| Health check | ![Health](screenshots/health-check.png) |
| Running locally in Docker | ![Docker](screenshots/docker-container-local-host%20.png) |

## Problems I Fixed

**1. Refreshing a page gave a 404**

Clicking around worked, but refreshing or opening any page other than the home page directly (e.g. `/tasks`, `/profile`) returned a 404. React Router handles routes in the browser, but on refresh nginx looks for a real file matching the path, which doesn't exist. Only `index.html` does. Added `try_files $uri $uri/ /index.html;` to `nginx.conf` so unknown paths fall back to the app.

Before:

![404 before](screenshots/404%20error%20.png)

After (refreshing pages on the live site):



https://github.com/user-attachments/assets/4a0bbb3c-1ed3-42ff-a0e6-59c571b95570








**2. Trivy blocked the image**

The first CI run failed on 13 HIGH findings in BusyBox, OpenSSL and libxml2. These came from the `nginx:alpine` base image, not my code, and fixed versions already existed. Added `RUN apk upgrade --no-cache` to the nginx stage and the scan passed.

![Trivy](screenshots/trivy-blocked-vulnerabilities.png)

**3. First deploy failed at the AWS login**

`Not authorized to perform sts:AssumeRoleWithWebIdentity`. The role trusted `repo:owner/repo:ref:refs/heads/main`, but this repo sends GitHub's newer immutable subject, which includes user and repo IDs. Checked what GitHub actually sends via its API and updated the trust policy to match.

**4. `http://` timed out**

The ALB had a port 80 listener that redirects to HTTPS, but its security group only allowed port 443, so HTTP traffic was dropped before reaching it. Added a port 80 ingress rule.

![Redirect](screenshots/http-to-https-redirect.png)

**5. Email links went to localhost**

Sign-up verification worked, but the link redirected to `localhost:5173`, so users saw an error. Supabase's Site URL was still the dev address. Changed it to the live domain and added it to the allowed redirect URLs.

## How I Worked

- Ran the app in Docker locally first, then built the infra with Terraform.
- Every change went through the same loop:

```
branch → pre-commit → PR → CI checks → merge → deploy → verify in AWS
```

- Read every `terraform plan` before applying, looking for anything being destroyed or replaced that shouldn't be.
- Kept PRs small (one fix or feature each), so it was easy to see what broke and roll back.

## Project Structure

```
.
├── .github/workflows/   # app-ci, infra-ci, deploy, destroy
├── app/                 # React app, Dockerfile, nginx.conf
├── bootstrap/           # state bucket, ECR, OIDC role, DNS zone (applied manually)
├── infra/               # VPC, ALB, ECS, IAM, ACM, security groups (applied by the pipeline)
│   └── modules/
├── screenshots/
├── .pre-commit-config.yaml
└── .tflint.hcl
```

## Getting Started

**Prerequisites:** Git, Docker, Terraform 1.10+, AWS CLI, an AWS account, a Supabase project.

**Run locally**

```bash
docker build -t give-a-hand \
  --build-arg VITE_SUPABASE_URL=<your-url> \
  --build-arg VITE_SUPABASE_ANON_KEY=<your-anon-key> \
  app
docker run --rm -p 8080:80 give-a-hand
```

Open `http://localhost:8080`. Health check: `http://localhost:8080/health`.

**Enable pre-commit**

```bash
pre-commit install
```

**Deploy to AWS**

1. Set your own values in `bootstrap/terraform.tfvars` and `infra/terraform.tfvars`, and the bucket name in `infra/backend.tf`
2. `terraform -chdir=bootstrap init && terraform -chdir=bootstrap apply` (once, from your machine)
3. Point the domain's NS records at the Route 53 name servers
4. Add GitHub secrets: `AWS_ROLE_ARN`, `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`
5. Merge to `main`, or run **Deploy** manually
6. Run **Destroy** when finished

## What I Learned

- OIDC is worth the extra setup. No AWS keys stored anywhere, and the role only works from `main`.
- Splitting `bootstrap/` from `infra/` means I can destroy everything that costs money without losing state, images or DNS.
- Most failures weren't in my code: base image CVEs, a security group missing a port, a changed OIDC subject format. Reading the actual error message solved most of them.
- Small PRs with CI checks made it easy to see exactly what broke.

## Future Improvements

- CloudWatch alarms with email alerts
- ECS Service Auto Scaling based on CPU
- Move Supabase values to SSM Parameter Store
