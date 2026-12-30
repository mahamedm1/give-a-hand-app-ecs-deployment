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

---

## Screenshots

| The app | A deploy: test, approve, check |
| :---: | :---: |
| ![Homepage](screenshots/readme/app.png) | ![Deploy steps](screenshots/readme/deploy-steps.png) |

| Crash test: users on the broken version (group a) | 100% moved back to the good version (group b) |
| :---: | :---: |
| ![Port 443 sending all users to group a](screenshots/readme/users-on-broken.png) | ![Port 443 sending all users to group b](screenshots/readme/users-back-on-good.png) |

| The alarm email that came with it | Rollback workflow, rebuilding from nothing |
| :---: | :---: |
| ![CloudWatch alarm email](screenshots/readme/alarm-email.png) | ![Rollback steps](screenshots/readme/rollback-steps.png) |

---

## Architecture

![Architecture diagram](screenshots/Architecture%20Diagram.drawio.svg)

- The load balancer (ALB) is the only public way in. Two tasks run in private subnets, one in each availability zone.
- HTTPS ends at the ALB with an ACM certificate. Port 80 only redirects to HTTPS.
- Port 443 serves users. Port 8443 serves the new version while it's being tested.
- Two target groups, a and b, keep the old and new versions apart during a release.
- A CloudWatch alarm watches the ALB for errors. It tells ECS to roll back and sends an email through SNS.
- Tasks pull images and send logs through one NAT gateway.
- Route 53 points `app.giveahand.uk` at the ALB. The domain is registered on Cloudflare, which delegates DNS to Route 53.

What each Terraform module does is in [infra/README.md](infra/README.md).

## Design Decisions

The app is a static React build, so Vercel or Netlify could host it for free. They also hide networking, load balancing, IAM, DNS and TLS, which are what this project is about.

Each decision links to the full reasoning in [docs/architecture-decisions.md](docs/architecture-decisions.md).

| Decision | Choice | What it costs |
| --- | --- | --- |
| [Compute](docs/architecture-decisions.md#compute) | ECS Fargate, not EC2 or EKS | More per hour than EC2 for tasks that are always on |
| [Release strategy](docs/architecture-decisions.md#release-strategy) | Blue-green, not a rolling deploy | Twice the tasks during a release, and more to configure |
| [Testing before the switch](docs/architecture-decisions.md#testing-before-the-switch) | Browser smoke test on port 8443 | A little time on each deploy, and 8443 is public |
| [Automatic rollback](docs/architecture-decisions.md#automatic-rollback) | Alarm on 5 or more ALB errors in a minute | Took about 3 minutes to go off, so some users saw errors |
| [Bake time](docs/architecture-decisions.md#bake-time) | 7 minutes | Every deploy takes 7 minutes longer to finish |
| [Networking](docs/architecture-decisions.md#networking) | Tasks in private subnets, one NAT gateway | If the NAT's zone fails, outbound traffic stops |
| [Bootstrap](docs/architecture-decisions.md#bootstrap) | State, images, DNS and alerts kept apart from the app | One extra `apply`, run by hand |
| [Logging in to AWS](docs/architecture-decisions.md#logging-in-to-aws) | GitHub OIDC, no access keys | More setup |
| [Image tags](docs/architecture-decisions.md#image-tags) | Commit SHA, immutable | The same commit can't be built and pushed twice |

## CI/CD

| Workflow | Runs when | What it does |
| --- | --- | --- |
| [`app-ci.yml`](.github/workflows/app-ci.yml) | `app/` changes | Lint, Docker build, Trivy scan |
| [`infra-ci.yml`](.github/workflows/infra-ci.yml) | `infra/` or `bootstrap/` changes | `fmt`, `validate`, TFLint, Checkov |
| [`deploy.yml`](.github/workflows/deploy.yml) | Merge to `main`, or by hand | Build, scan, push, `terraform apply`, smoke test, switch users |
| [`rollback.yml`](.github/workflows/rollback.yml) | By hand | Puts an earlier image back, with no rebuild |
| [`destroy.yml`](.github/workflows/destroy.yml) | By hand | Removes everything in `infra/` |

How a release reaches users:

1. The image is built, scanned by Trivy and pushed to ECR with the commit SHA as its tag.
2. Terraform points ECS at the new image. ECS starts new tasks beside the old ones.
3. ECS pauses. The pipeline opens the new version on port 8443 in a real browser and tests it.
4. **If the test fails**, the pipeline tells ECS to roll back. Users never leave the old version.
5. **If it passes**, all users move to the new version at once.
6. ECS keeps the old version for 7 minutes. If the alarm goes off, it moves users back.
7. The pipeline only goes green once ECS reports the release as `SUCCESSFUL`.

The two scripts behind steps 3 and 7 are explained in [.github/workflows/README.md](.github/workflows/README.md).

## Testing

I broke the app on purpose, to find out what the pipeline would miss. Each gap led to the next fix.

| What I broke | What caught it | What users saw | Recovery |
| --- | --- | --- | --- |
| Wrong Supabase URL | Nothing. The pipeline was green | Tasks didn't load | About 15 min, with a rebuild |
| The same, after adding Rollback | Nothing | Tasks didn't load | About 5 min |
| The same, after adding a smoke test | Smoke test | Tasks didn't load until the rollback | About 4 min |
| Nginx page routing, rolling deploy | Smoke test, after release | 404s for about 9 min | About 5 min |
| The same, with blue-green | Smoke test, **before** release | **Nothing.** All 343 checks returned 200 | Automatic, about 1 min |
| Crash after release, no alarm | Nothing. ECS said `SUCCESSFUL` | Errors on and off | By hand |
| The same, with the alarm | CloudWatch alarm | Errors on and off | **Automatic, about 3½ min** |

Timelines, evidence and what changed after each one are in [docs/testing.md](docs/testing.md).

## Security

- GitHub Actions logs in with OIDC. The role only trusts this repo's `main` branch.
- The pipeline role only has the permissions it uses, and can't change its own.
- Trivy blocks images with HIGH or CRITICAL vulnerabilities that have a fix.
- Checkov and TFLint run on every Terraform change. Skipped checks have a reason next to them.
- pre-commit runs `fmt`, `validate`, TFLint and private key detection before each commit.
- The state bucket is encrypted, versioned, private and protected with `prevent_destroy`.
- ECS tasks only accept traffic from the ALB's security group.
- The ALB requires TLS 1.2 or newer and drops invalid headers.

## Monitoring

- The CloudWatch alarm goes off at 5 or more ALB errors in a minute. During a release it rolls back. At any time it sends an email.
- Container logs go to CloudWatch Logs and are kept for 7 days.
- Container Insights records CPU and memory.
- The ALB checks `/health` on each task, and ECS replaces unhealthy ones.

## Cost

Rough cost if left running 24/7 in eu-west-2:

| Resource | About, per month |
| --- | --- |
| NAT gateway | $35 |
| ALB | $22 |
| Fargate (0.25 vCPU / 0.5 GB, 2 tasks) | $20 |
| Public IPv4 addresses | $11 |
| Other (logs, Route 53, ECR, S3) | $3 |
| **Total** | **$90** |

The app is destroyed when it isn't needed. `bootstrap/` stays up for pennies.

## Problems I Fixed

**1. Refreshing a page gave a 404**

React Router handles pages in the browser, but on a refresh Nginx looks for a real file with that name. Only `index.html` exists. Adding `try_files $uri $uri/ /index.html;` sends unknown paths to the app.

Before, running the container on my machine:

![404 before the fix](screenshots/404%20error%20.png)

After, refreshing pages on the live site:

https://github.com/user-attachments/assets/4a0bbb3c-1ed3-42ff-a0e6-59c571b95570

**2. Rollback failed when I needed it**

The first Rollback after moving to blue-green went red in 47 seconds. The script asked ECS for the newest deployment 8 seconds before ECS had created ours, so it read the previous one. It now checks that the deployment is running our image, and waits if it isn't. [PR 35](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/pull/35)

**3. The pipeline went green after a rollback**

In the crash test, ECS put users back on the old version, and the Deploy run still said success. It only checked that the site was up. It now fails unless ECS reports our own release as `SUCCESSFUL`. [PR 41](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/pull/41)

**4. Trivy blocked the image**

The first CI run found 13 HIGH vulnerabilities in the `nginx:alpine` base image, all with fixes available. Adding `RUN apk upgrade --no-cache` cleared them.

![Trivy](screenshots/trivy-blocked-vulnerabilities.png)

**5. The first deploy couldn't log in to AWS**

`Not authorized to perform sts:AssumeRoleWithWebIdentity`. The role expected `repo:owner/repo:ref:refs/heads/main`, but GitHub sends a newer format for this repo, with user and repo IDs in it. I checked what GitHub sends and updated the trust policy to match.

**6. `http://` timed out**

The ALB had a listener to redirect port 80, but its security group only allowed 443. Adding a port 80 rule fixed it.

**7. Sign-up emails linked to localhost**

Supabase's Site URL was still the development address. Changing it to the live domain fixed the links.

## How I Worked

Every change went through the same steps:

```
ticket → branch → commit → pull request → checks pass → merge → deploy → verify in AWS
```

- **Tickets:** bigger pieces of work started as a GitHub issue, with a "done when" list I ticked off as each part was proven. [Example](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/issues/37)
- **Branches:** named for the kind of work, such as `feat/`, `fix/`, `docs/` and `test/`.
- **Commits:** the same prefixes, with a message that says what changed, such as `fix: fail the deploy when ECS rolls back`.
- **Pull requests:** kept small and focused, so it was easy to see what broke and undo it. Checks run on each one that touches the app or Terraform.
- **Plans:** I read the Terraform plan for anything being replaced or destroyed that shouldn't be.
- **Break tests:** each deliberate break had its own pull request, then a revert, so the history shows what was broken and when it was fixed.

## Project Structure

| Folder | What's in it |
| --- | --- |
| [`app/`](app/) | React app, Dockerfile and Nginx config |
| [`bootstrap/`](bootstrap/) | State bucket, ECR, OIDC role, DNS zone and alert topic. Applied by hand, never destroyed |
| [`infra/`](infra/) | VPC, ALB, ECS, IAM, certificate and alarm. Applied by the pipeline |
| [`smoke/`](smoke/) | The browser smoke test |
| [`.github/`](.github/workflows/) | Workflows, and the scripts they use |
| [`docs/`](docs/) | Decisions and test results |

## Getting Started

**You need:** Git, Docker, Terraform 1.10+, AWS CLI, an AWS account and a Supabase project.

**Run it locally**

```bash
docker build -t give-a-hand \
  --build-arg VITE_SUPABASE_URL=<your-url> \
  --build-arg VITE_SUPABASE_ANON_KEY=<your-anon-key> \
  app
docker run --rm -p 8080:80 give-a-hand
```

Open `http://localhost:8080`. The health check is at `http://localhost:8080/health`.

**Turn on pre-commit**

```bash
pre-commit install
```

**Deploy it to AWS**

1. Set your own values in `bootstrap/terraform.tfvars` and `infra/terraform.tfvars`, and the bucket name in `infra/backend.tf`.
2. Run `terraform -chdir=bootstrap init && terraform -chdir=bootstrap apply` once, from your machine.
3. Confirm the alert subscription from the email AWS sends you.
4. Point the domain's NS records at the Route 53 name servers.
5. Add the GitHub secrets `AWS_ROLE_ARN`, `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY`.
6. Merge to `main`, or run **Deploy** by hand.
7. Run **Destroy** when you're finished.

**8. The pipeline could make itself admin**

The pipeline role could attach any policy to any role named `give-a-hand-*`, and its own name matched. AWS's policy simulator confirmed it could give itself admin. I limited it to the two roles and two policies the app needs, then replaced `PowerUserAccess` with a policy based on the calls CloudTrail recorded. Deploy, Rollback and Destroy all passed with the new permissions. [PR 45](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/pull/45)

## Future Improvements

- Scale the number of tasks on CPU with ECS Service Auto Scaling
- Turn on ALB access logs, to see which requests failed
