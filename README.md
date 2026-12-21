# Give a Hand on AWS ECS Fargate

![Terraform](https://img.shields.io/badge/IaC-Terraform-7B42BC)
![ECS](https://img.shields.io/badge/Compute-ECS%20Fargate-FF9900)
![Docker](https://img.shields.io/badge/Container-Docker-2496ED)
![GitHub Actions](https://img.shields.io/badge/CI%2FCD-GitHub%20Actions-2088FF)
![OIDC](https://img.shields.io/badge/Auth-OIDC-181717)
![Trivy](https://img.shields.io/badge/Scan-Trivy-1904DA)
![Checkov](https://img.shields.io/badge/Scan-Checkov-4C1)

A React app deployed to AWS ECS Fargate. Infrastructure is built with Terraform and deployed through GitHub Actions.

<!-- ✏️ YOUR WORDS: 2–3 lines. What the app does, and what you set out to learn. -->

## Contents

- [Architecture](#architecture)
- [Design Decisions](#design-decisions)
- [CI/CD](#cicd)
- [Security](#security)
- [Monitoring](#monitoring)
- [Cost](#cost)
- [Screenshots](#screenshots)
- [Problems I Fixed](#problems-i-fixed)
- [Project Structure](#project-structure)
- [How to Deploy](#how-to-deploy)
- [What I Learned](#what-i-learned)
- [Future Improvements](#future-improvements)

Give a Hand is a community app where people post small tasks they need help with and swap skills with others nearby. It has chat, reviews and community groups, with Supabase for auth and data.

This repo runs it on AWS: containerised with Docker, deployed to ECS Fargate across two availability zones, built with Terraform, and shipped by GitHub Actions with security scanning and no stored AWS keys.

## Architecture

![Architecture diagram](screenshots/Architecture%20Diagram.drawio.svg)

- The ALB is the only public entry point. Two tasks run in private subnets, one in each availability zone.
- HTTPS ends at the ALB (ACM certificate). Port 80 only redirects to HTTPS.
- Tasks pull images and send logs through a single NAT gateway.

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

## CI/CD

| Workflow | Trigger | What it does |
|---|---|---|
| `app-ci.yml` | Push / PR changing `app/` | Lint, Docker build, Trivy scan |
| `infra-ci.yml` | Push / PR changing `infra/` or `bootstrap/` | `fmt`, `validate`, TFLint, Checkov |
| `deploy.yml` | Merge to `main`, or manual | Build → scan → push to ECR → `terraform apply` → `/health` check |
| `destroy.yml` | Manual only, must type `destroy` | `terraform destroy` on `infra/` |

Deploy flow:

```
commit SHA → docker build → Trivy → ECR :<sha> → terraform apply -var image_tag=<sha> → curl /health
```

Trivy runs in both CI and deploy. CI catches problems before merging. Deploy scans the exact image going to ECR, so a vulnerability published after CI passed still gets caught, and infra-only changes (which skip App CI) are scanned too.

## Security

- GitHub Actions logs in with OIDC. The role only trusts this repo's `main` branch.
- Trivy blocks images with HIGH or CRITICAL fixable vulnerabilities.
- Checkov and TFLint run on every Terraform change. Skipped checks have a reason next to them.
- pre-commit runs `fmt`, `validate`, TFLint and private key detection before each commit.
- State bucket: encrypted, versioned, public access blocked, `prevent_destroy`.
- ECS tasks only accept traffic from the ALB security group.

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

<!-- On GitHub: edit README, delete this comment, drag Video.mp4 here. Keep the link on its own line. -->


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

## How to Deploy

1. `terraform -chdir=bootstrap apply` (once, from your machine)
2. Point the domain's NS records at the Route 53 name servers
3. Add GitHub secrets: `AWS_ROLE_ARN`, `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`
4. Merge to `main`, or run **Deploy** manually
5. Run **Destroy** when finished

## What I Learned

- OIDC is worth the extra setup. No AWS keys stored anywhere, and the role only works from `main`.
- Splitting `bootstrap/` from `infra/` means I can destroy everything that costs money without losing state, images or DNS.
- Most failures weren't in my code: base image CVEs, a security group missing a port, a changed OIDC subject format. Reading the actual error message solved most of them.
- Small PRs with CI checks made it easy to see exactly what broke.

## Future Improvements

- Move Supabase values to SSM Parameter Store
- Tighter IAM for the GitHub role instead of `PowerUserAccess`
- CloudWatch alarms with email alerts
- Non-root container and read-only root filesystem
- Code splitting (the JS bundle is ~1.1 MB)
- Fix the 9 React `useEffect` lint warnings
