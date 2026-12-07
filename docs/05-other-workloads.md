# 05 - Guards, Chores & Alarm Clocks: DaemonSet, Job, CronJob

> Time: ~45 minutes | You learn: when to use DaemonSet, Job, CronJob, and StatefulSet (a taste)

## The story

Deployments are for workers that should run **forever** and be spread around. But a kingdom needs other kinds of help:

| Need | Object | Castle story |
|------|--------|--------------|
| One guard on **every** castle | **DaemonSet** | A watchtower guard in each castle |
| Do this chore **once** | **Job** | "Paint the north wall", then stop |
| Do this chore **on a schedule** | **CronJob** | An alarm clock that assigns chores |
| Keep numbered houses with their own shelves | **StatefulSet** | Numbered houses that remember who they are (chapter 09) |

The rule of thumb:

- Long-running service? **Deployment**.
- One per node (logging, monitoring, networking, eBPF)? **DaemonSet**.
- Run-to-completion (migration, backup, batch)? **Job**.
- Run-to-completion on a clock? **CronJob**.
- Stable names and storage per replica (databases)? **StatefulSet**.

## Your mission 1: the guard on every castle

```bash
cat labs/05-workloads/workloads.yaml
kubectl apply -f labs/05-workloads/workloads.yaml
kubectl get daemonsets
kubectl get pods -l app=node-spy -o wide
```

You should see 2 `node-spy` Pods, one on each worker node. There is no Pod on the control-plane node because it has a taint ("no visitors"), which we cover in chapter 11.

DaemonSets are how node-level agents are deployed: log shippers, monitoring agents, CNI plugins, and eBPF tools like Beyla. Your `k8s-otel-observability-lab` uses exactly this pattern for Alloy and Beyla.

## Your mission 2: the one-time chore

```bash
kubectl get jobs
kubectl get pods -l job-name=one-time-hello
kubectl logs job/one-time-hello
kubectl get job one-time-hello -o wide
```

The Job runs a container, waits for it to exit with code 0, and remembers that the work is done. If the container fails, the Job retries (up to `backoffLimit`). A Job is not restarted when it succeeds.

Things that trip people up:

- `restartPolicy` in a Job Pod must be `Never` or `OnFailure` (not `Always`).
- If you change a Job's template, you cannot update it in place. Delete and recreate it.
- Completed Pods stay around so you can read their logs, until you clean them up (`kubectl delete job ...`).

## Your mission 3: the alarm clock

```bash
kubectl get cronjobs
kubectl get pods --watch
```

The CronJob `minute-hello` creates a new Job every minute (schedule `* * * * *`). Wait up to a minute and you will see Pods named like `minute-hello-28912345-xxxxx` appear, run, and finish. Press `Ctrl+C` when you are bored.

Cron schedule cheat sheet (five fields: minute hour day-of-month month day-of-week):

| Schedule | Meaning |
|----------|---------|
| `* * * * *` | every minute |
| `*/5 * * * *` | every 5 minutes |
| `0 * * * *` | top of every hour |
| `0 2 * * *` | every day at 02:00 |
| `0 2 * * 1` | every Monday at 02:00 |

Useful CronJob settings:

- `suspend: true` - pause the alarm clock.
- `startingDeadlineSeconds` - if a run is missed, how late may it still start?
- `successfulJobsHistoryLimit` / `failedJobsHistoryLimit` - how many old Jobs to keep.

Pause and resume:

```bash
kubectl patch cronjob minute-hello -p '{"spec":{"suspend":true}}'
kubectl get cronjob minute-hello
kubectl patch cronjob minute-hello -p '{"spec":{"suspend":false}}'
```

## Cleanup

```bash
kubectl delete -f labs/05-workloads/workloads.yaml
kubectl get pods
```

## Challenge

Create a CronJob that runs every 2 minutes and prints `Feeding the castle cats`. Then suspend it, confirm no new Jobs appear for a few minutes, and finally delete it.

Hint: copy the `minute-hello` block and change `schedule` and the `command`.

## Check yourself

1. Which object would you use for a log collector that must run on every node?
2. What happens when a Job's container fails? What about when it succeeds?
3. Why is a DaemonSet better than a Deployment with a huge replica count for node agents?

<details>
<summary>Show answers</summary>

1. A DaemonSet.
2. If the container fails, the Job retries (up to `backoffLimit`). If it succeeds, the Job is marked complete and nothing restarts.
3. A DaemonSet guarantees exactly one Pod per matching node, tracks nodes joining and leaving, and uses node selectors/tolerations. A Deployment cannot guarantee one-per-node and would not follow new nodes automatically.

</details>

---

Next: [06 - The Front Desk](06-services.md)
