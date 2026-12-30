# Architecture decisions

What I chose, what I turned down, and what each choice costs. Test results are in [testing.md](testing.md).

## Compute

**Choice:** ECS Fargate, with two tasks, one in each availability zone.

| Option | Why not |
| --- | --- |
| EC2 | Servers to patch and scale |
| EKS | A whole Kubernetes cluster for one service |
| Vercel or Netlify | Hides the networking, IAM and TLS this project is about |

**Why:** no servers to manage, with full control of the network around it. Two tasks keep the app up if one task or one zone fails.

**What it costs:** Fargate costs more per hour than EC2 for tasks that are always on, and the second task doubles that part of the bill.

## Release strategy

**Choice:** blue-green, using the version built into ECS.

**Why:** a rolling deploy replaces tasks one at a time, so users reach the new version before it's been tested, and old and new run side by side. In my test, that meant 404s for about 9 minutes. With blue-green, the same mistake never reached a user.

The old version also stays running for a while, so going back only means changing one load balancer rule.

**What it costs:** four tasks instead of two during a release. It also needs a second target group, a test port and an extra IAM role.

**Worth knowing:** Terraform sets the starting traffic weights once, then ignores them (`ignore_changes = [action]`). ECS changes them on every release. Without that line, the next `apply` could send users to an empty group.

## Testing before the switch

**Choice:** ECS pauses once the new version is up. The pipeline opens it on port 8443 in a real browser, then tells ECS to continue or roll back. With no answer in 15 minutes, ECS rolls back by itself.

**Why a browser:** `/health` is a fixed reply from Nginx. It returned `200` in every test I ran, including the ones where the app was broken.

**Why port 8443:** a certificate covers a domain name, not a port. The same certificate works, with no new DNS record.

**What it costs:** a little time on each deploy, about 20 seconds on the run I timed. Port 8443 is public too, so during a release a stranger could see a version that is about to be public anyway. For something sensitive, I'd run the test from inside a private network.

## Automatic rollback

**Choice:** a CloudWatch alarm on `HTTPCode_ELB_5XX_Count`, at 5 or more in one minute.

**Why that metric:** it counts errors made by the load balancer. A crashed container can't report anything, and `HTTPCode_Target_5XX_Count` recorded no errors during my crash test.

**Why no data counts as fine:** the load balancer sends nothing when there are no errors, so silence means healthy.

**What it costs:** it took just over 3 minutes to go off, so some users saw errors first. It only rolls back during a release. After that it sends an email, and I run Rollback.

## Bake time

**Choice:** 7 minutes. This is how long ECS keeps the old version after users move.

**Why:** the alarm needed just over 3 minutes, and with 5 minutes of bake time it only just made it. Seven leaves more room.

**What it costs:** every deploy takes 7 minutes longer to finish. A release that breaks after that won't be rolled back automatically. There's no perfect number: longer catches more, and slows down every release.

## Networking

**Choice:** tasks in private subnets, with one NAT gateway for outbound traffic.

**Why:** nothing on the internet can reach a task directly. One NAT gateway instead of two halves the biggest cost in the project.

**What it costs:** if that zone fails, tasks in the other one lose outbound traffic, so they can't pull images or send logs.

## Bootstrap

**Choice:** a separate `bootstrap/` folder for the state bucket, ECR, OIDC role, DNS zone and alert topic.

**Why:** I can destroy everything that costs real money and still keep the images, DNS and email subscription. That's how Rollback can rebuild the whole environment in about 6½ minutes.

**What it costs:** one extra `terraform apply`, run by hand from my machine.

## Logging in to AWS

**Choice:** GitHub Actions logs in with OIDC and gets temporary credentials.

**Why:** there are no access keys to leak or rotate, and the role only trusts this repo's `main` branch. It only has the permissions the pipeline uses, based on the calls CloudTrail recorded during real runs.

**What it costs:** more to set up. If the pipeline starts using a new AWS service, I have to add its permissions in `bootstrap/` first, or the deploy fails.

## Image tags

**Choice:** the commit SHA, with immutable tags in ECR.

**Why:** every running version traces back to one commit, and no one can replace an image under the same tag. Rollback depends on this.

**What it costs:** the same commit can't be built and pushed twice, so rebuilding needs a new commit. ECR keeps the last 10 images, which is also how far back Rollback can go.
