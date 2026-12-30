# Testing

A pipeline can say a release worked when it didn't. I broke the app on purpose to find out where that happens, then fixed each gap and tested again.

| Test | Before | After |
| --- | --- | --- |
| [Wrong Supabase URL](#wrong-supabase-url) | Pipeline green, 15 minutes to recover | Pipeline red, about 4 minutes to recover |
| [Broken page routing](#broken-page-routing) | Users got 404s for about 9 minutes | Users saw nothing |
| [Crash after release](#crash-after-release) | ECS kept the broken version | ECS rolled back in about 3½ minutes |
| [Rollback](#rollback) | Failed in 47 seconds | Works, even from a destroyed environment |

All times are UK time, December 2026.

---

## Wrong Supabase URL

**What I broke:** the Supabase URL, which is built into the app's JavaScript. `/health` can't notice, because it's a fixed reply from Nginx.

| | Test 1 | Test 2 | Test 3 |
| --- | --- | --- | --- |
| What was new | Nothing | Rollback workflow | Browser smoke test |
| Pipeline | Green | Green | **Red**, 6 min after the merge |
| Who noticed | Me | Me | The smoke test |
| Recovery | Rebuilt the image | Rollback | Rollback |
| Time to recover | About 15 min | About 5 min | **About 4 min** |

| Broken | Fixed |
| :---: | :---: |
| ![Tasks failing to load](../screenshots/supabase-break-blurred.png) | ![Tasks loading again](../screenshots/supabase-fixed-blurred.png) |

**What I changed**
- Added a Rollback workflow that puts an earlier image back without a rebuild. [PR 17](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/pull/17)
- Added a smoke test that opens the site in a real browser and checks that tasks load. [PR 22](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/pull/22)

Tickets: [18](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/issues/18), [20](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/issues/20), [21](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/issues/21)

---

## Broken page routing

**What I broke:** I removed the `try_files` line from the Nginx config. The home page and `/health` still work, but pages like `/tasks` return a 404.

| | Rolling deploy | Blue-green |
| --- | --- | --- |
| Smoke test ran | After users got the new version | **Before** users got it |
| What users saw | 404s for about 9 minutes | Nothing |
| Recovery | I ran Rollback, about 5 min | Automatic, about 1 min |

During the blue-green test I checked both ports about every two seconds:

| Port | 200 | 404 |
| --- | --- | --- |
| **443**, users | **343** | **0** |
| 8443, the new version being tested | 303 | 40 |

![Port 8443 returning 404 while port 443 stays on 200](../screenshots/smoke-tests-fail-log.png)

The smoke test failed at 13:13:44. The pipeline rejected the release a second later, and ECS had finished rolling back by 13:14:41.

**What I changed:** moved from rolling deploys to blue-green, with a pause for the smoke test. [PR 32](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/pull/32), [PR 33](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/pull/33)

Runs: [rolling deploy](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/actions/runs/52189443116), [blue-green](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/actions/runs/52301765830). Tickets: [28](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/issues/28), [31](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/issues/31)

---

## Crash after release

**What I broke:** Nginx stopped itself 3 minutes after each container started. That's late enough to pass the smoke test, and early enough to crash while ECS still has the old version ready.

| | Without the alarm | With the alarm |
| --- | --- | --- |
| ECS result | `SUCCESSFUL` | `ROLLBACK_SUCCESSFUL` |
| Users ended up on | The crashing version | The good version |
| Recovery | I ran Rollback | **Automatic** |
| Alert | None | Email |

### Without the alarm

My checks of the live site got 26 × `502`, 10 × `503` and 8 with no answer, next to 697 × `200`. ECS kept replacing the crashed containers with the same broken version, then removed the good one.

![Errors on the live site during the first crash](../screenshots/run-1-alarm-no-rollback.png)

Bake time only keeps the old version ready. Something else has to tell ECS to go back.

### With the alarm

| Time | What happened |
| --- | --- |
| 13:50:32 | Users moved to the crashing version |
| 13:51:44 | First error |
| 13:55:00 | Alarm went off, and the email was sent |
| 13:55:02 | ECS started the rollback |
| 13:55:11 | Users back on the good version, **3 min 27 s after the first error** |
| 13:55:55 | ECS reported `ROLLBACK_SUCCESSFUL` |

| Users on the crashing version | Users moved back |
| :---: | :---: |
| ![Port 443 sending all users to group a](../screenshots/readme/users-on-broken.png) | ![Port 443 sending all users to group b](../screenshots/readme/users-back-on-good.png) |

![The alarm email](../screenshots/sns-notif.png)

### Two weak spots it showed

**The pipeline still went green.** It only checked that the site was up, and the site was up, on the old version. It now waits for ECS and fails unless our own release is `SUCCESSFUL`.

**It was close.** The alarm went off about a minute before the 5-minute bake time ended. Bake time is now 7 minutes.

I ran the new check against both real releases: it passed the first and failed the one that had rolled back. The next good release then went through with both changes:

![The new check waiting until ECS reports SUCCESSFUL](../screenshots/deploy-check-live.png)

**What I changed:** added the alarm in [PR 38](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/pull/38), then the check and the longer bake time in [PR 41](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/pull/41).

Runs: [without the alarm](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/actions/runs/52530316773), [with the alarm](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/actions/runs/52534011806), [good release](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/actions/runs/52539035932). Ticket: [37](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/issues/37)

---

## Rollback

**What broke by itself:** the first Rollback after moving to blue-green went red in 47 seconds.

| Before the fix | After the fix |
| :---: | :---: |
| ![Rollback failing at the pause step](../screenshots/rollback-fail.png) | ![Rollback passing every step](../screenshots/rollback-success.png) |

The script asked ECS for the newest deployment 8 seconds before ECS had created ours. It read the previous one, which had already been rejected, and stopped.

**What I changed:** the script checks that the deployment is running our image. If it isn't, it waits 10 seconds and looks again. [PR 35](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/pull/35)

| Rollback after the fix | Users moved | Whole run |
| --- | --- | --- |
| On a running app | About 2 min | 9 min 11 s, including bake time |
| From a destroyed environment | | 6 min 25 s |

**What I took from it:** test the emergency workflow before an emergency, and again every time it changes.

Runs: [failed](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/actions/runs/52303047032), [from a destroyed environment](https://github.com/mahamedm1/give-a-hand-app-ecs-deployment/actions/runs/52644806642)
