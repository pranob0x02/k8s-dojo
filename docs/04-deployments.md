# 04 - Hiring Bosses: Deployments, ReplicaSets, rollouts

> Time: ~60 minutes | You learn: Deployment, ReplicaSet, self-healing, scaling, rolling updates, rollback

## The story

A bare Pod is one worker in one house. If the house burns down, nobody rebuilds it. That is a terrible way to run a kingdom.

So we hire a **hiring boss**: a **Deployment**. You tell the boss:

> "Keep exactly 3 web workers alive, always."

The boss writes the order on a clipboard called a **ReplicaSet**. The ReplicaSet is the thing that actually counts Pods and creates or deletes them. The Deployment is the manager that hires a *new* ReplicaSet whenever you change the blueprint (a new image version), so it can do a safe swap.

```
Deployment  ->  ReplicaSet  ->  Pods
(the boss)      (the clipboard)   (the workers)
```

You almost never create ReplicaSets yourself. You create Deployments and Kubernetes builds the rest.

## Your mission 1: meet the boss

```bash
cat labs/04-deployments/deployment.yaml
kubectl apply -f labs/04-deployments/deployment.yaml
kubectl get deployments,replicasets,pods --show-labels
```

You should see 3 Pods and 1 ReplicaSet. The Pod names look like `web-7c9d8f6b5d-abc12`: the middle part is the ReplicaSet, the last part is random.

Watch self-healing with your own eyes. Pick one Pod and delete it:

```bash
kubectl get pods -l app=web
kubectl delete pod <one-web-pod>
kubectl get pods -l app=web --watch
```

A replacement appears within seconds. The ReplicaSet noticed "3 desired, 2 actual" and fixed it. Press `Ctrl+C`.

Scale up and down:

```bash
kubectl scale deployment web --replicas=5
kubectl get pods -l app=web
kubectl scale deployment web --replicas=2
```

## Your mission 2: a rolling update

Change the image. This is how you deploy a new version:

```bash
kubectl set image deployment/web web=nginx:1.27-alpine
kubectl rollout status deployment/web
kubectl rollout history deployment/web
```

Then do it wrong on purpose. Notice the typo (`alpin`, not `alpine`):

```bash
kubectl set image deployment/web web=nginx:1.27-alpin
kubectl get pods -l app=web
kubectl rollout status deployment/web --timeout=60s
```

The new Pod cannot pull its image, so it stays in `ImagePullBackOff`. The old Pods are still serving traffic - the Deployment's rolling update is stuck but not catastrophic. Look at the details:

```bash
kubectl describe pod <the-new-pod>
kubectl get deployment web -o wide
```

Now roll back:

```bash
kubectl rollout undo deployment/web
kubectl rollout status deployment/web
kubectl get pods -l app=web
```

`rollout undo` is your "oops" button. It works because the Deployment keeps old ReplicaSets around as revision history.

## The knobs that control the swap

In the manifest:

```yaml
strategy:
  type: RollingUpdate
  rollingUpdate:
    maxSurge: 1          # how many extra Pods may exist during an update
    maxUnavailable: 0    # how many Pods may be missing during an update
```

With this setting Kubernetes starts 1 new Pod, waits until it is ready, then removes 1 old Pod, and repeats. Users never see fewer than the desired count. If `maxUnavailable` were `1`, it would kill one old Pod first (faster, but less safe).

`Recreate` is the other strategy: kill everything, then start everything. Faster, but there is downtime.

## Image tags matter

- `nginx:1.27-alpine` is a precise blueprint.
- `nginx:1.27` gets patches, which is sometimes fine.
- `nginx:latest` is a lottery ticket. Two nodes can pull different images with the same name, and Kubernetes will not know the difference. Avoid it in real life.

## Challenge

1. Scale to 4 replicas.
2. Update to `nginx:1.28-alpine` (check it exists first; if not, pick another real tag).
3. Watch the rollout one Pod at a time with:

```bash
kubectl get pods -l app=web --watch
```

4. Then set `maxUnavailable: 1` and `maxSurge: 0` in the manifest, apply, and update the image again. Explain what feels different.

To clean up the whole family:

```bash
kubectl delete -f labs/04-deployments/deployment.yaml
```

Delete the Deployment and observe that its ReplicaSet and Pods are deleted too (cascading delete).

## Check yourself

1. What is the relationship between a Deployment, a ReplicaSet, and a Pod?
2. What happens to traffic and Pods when a rolling update is stuck on a bad image?
3. Why does `rollout undo` work so quickly?

<details>
<summary>Show answers</summary>

1. A Deployment manages ReplicaSets. A ReplicaSet makes sure the right number of matching Pods exist. A Pod runs the containers.
2. Old Pods keep serving. New Pods are stuck starting, so the rollout pauses. No capacity is lost, but the new version never fully arrives.
3. The Deployment kept the previous ReplicaSet (revision history), so undoing just scales the old ReplicaSet back up and the bad one down.

</details>

---

Next: [05 - Guards, Chores & Alarm Clocks](05-other-workloads.md)
