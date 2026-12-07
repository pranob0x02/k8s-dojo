# 11 - Fitting Workers In: resources, scheduling, taints, drain, PDB

> Time: ~75 minutes | You learn: requests, limits, QoS, OOMKilled, nodeSelector, taints/tolerations, drain, PDB

## The story

Each castle (node) has a fixed amount of food and beds (CPU and memory). The matchmaker (scheduler) must fit new houses somewhere without overloading a castle.

- **Requests** = the lunchbox a worker reserves. The scheduler only places the Pod on a node with enough unreserved food.
- **Limits** = the hard cap. Eat more memory than allowed and the worker is removed (OOMKilled). Use too much CPU and the worker is slowed down (throttled), not killed.
- **QoS class** = the eviction priority: Guaranteed > Burstable > BestEffort.
- **Taint** = a sign on a castle: "no visitors unless they have this badge."
- **Toleration** = the badge that lets a Pod ignore a taint.
- **nodeSelector / affinity** = where a Pod prefers or insists on living.
- **PodDisruptionBudget (PDB)** = the minimum number of workers that must stay alive during planned moves.
- **cordon / drain** = stop new work arriving / move existing work away.

## Your mission A: eat too much (requests, limits, OOM)

```bash
cat labs/11-scheduling/resources.yaml
kubectl apply -f labs/11-scheduling/resources.yaml
kubectl get pods hungry guaranteed besteffort
kubectl describe pod hungry | grep -i -B2 -A4 'oom\|last state'
kubectl get pod hungry -o jsonpath='{.status.containerStatuses[0].lastState.terminated.reason}'; echo
```

The `hungry` Pod asks the `stress` tool to allocate 300 MiB, but its memory limit is 150 Mi. The kernel kills it. Look for `OOMKilled` and a climbing restart count.

The three Pods demonstrate the three QoS classes:

```bash
for p in hungry guaranteed besteffort; do
  echo -n "$p: "; kubectl get pod $p -o jsonpath='{.status.qosClass}'; echo
done
```

- `guaranteed` has requests == limits for CPU and memory.
- `hungry` has both but they differ -> Burstable.
- `besteffort` has neither -> BestEffort (first to be evicted when a node is under pressure).

## Your mission B: choose a castle (nodeSelector)

```bash
cat labs/11-scheduling/placement.yaml
kubectl get nodes --show-labels
kubectl apply -f labs/11-scheduling/placement.yaml
kubectl get pod ssd-pod
kubectl describe pod ssd-pod | tail -15
```

The Pod wants a node labelled `disk=ssd`, which does not exist yet, so it stays **Pending**. The scheduler keeps retrying. Now label a node:

```bash
kubectl label node k8s-dojo-worker disk=ssd
kubectl get pod ssd-pod -o wide --watch
```

Within seconds the Pod is scheduled to that node. Press `Ctrl+C`.

Taints work the other way around - the castle rejects visitors:

```bash
kubectl taint nodes k8s-dojo-worker2 games=closed:NoSchedule
kubectl describe node k8s-dojo-worker2 | grep -A2 Taints
kubectl apply -f labs/11-scheduling/toleration-pod.yaml
kubectl get pod toleration-pod -o wide
```

The Pod has a matching toleration and a `nodeSelector` for worker2, so it is allowed in. Remove the taint when done:

```bash
kubectl taint nodes k8s-dojo-worker2 games=closed:NoSchedule-
```

## Your mission C: moving day (drain + PDB)

```bash
cat labs/11-scheduling/pdb.yaml
kubectl apply -f labs/11-scheduling/pdb.yaml
kubectl get pods -l app=survivor -o wide
kubectl get pdb
```

Now try to empty one castle while keeping all 4 workers alive:

```bash
kubectl drain k8s-dojo-worker --ignore-daemonsets --delete-emptydir-data --timeout=25s
```

The drain fails. The PDB says `minAvailable: 100%` - evicting even one Pod would violate it. Read the error; it names the eviction and the budget.

Let the move happen instead:

```bash
kubectl patch pdb survivor-pdb -p '{"spec":{"minAvailable":2}}'
kubectl drain k8s-dojo-worker --ignore-daemonsets --delete-emptydir-data --timeout=90s
kubectl get pods -l app=survivor -o wide
kubectl get nodes
```

The node is now `SchedulingDisabled` (cordoned) and the Pods moved to the other worker. Bring it back:

```bash
kubectl uncordon k8s-dojo-worker
kubectl get nodes
```

`--delete-emptydir-data` is required when Pods use emptyDir; Kubernetes makes you confirm data loss. DaemonSet Pods are ignored with `--ignore-daemonsets`.

## Challenge

1. Create a Pod with `requests.cpu: "500"` (500 CPUs). Watch it stay Pending and read the scheduler's event.
2. Add a `topologySpreadConstraint` that spreads `survivor` Pods across nodes, then delete the Pods and watch them land evenly.
3. Explain why a memory limit violation kills a container while a CPU limit violation usually only slows it down.

Clean up:

```bash
kubectl delete -f labs/11-scheduling/
kubectl label node k8s-dojo-worker disk-
kubectl get pods
```

## Check yourself

1. What is the difference between a request and a limit?
2. What are the three QoS classes, and which is evicted first?
3. What does a PodDisruptionBudget actually protect, and when does it apply?

<details>
<summary>Show answers</summary>

1. A request is reserved capacity used by the scheduler to place the Pod. A limit is the maximum the container may consume at runtime.
2. Guaranteed (requests == limits), Burstable (some requests/limits but not equal), BestEffort (none). BestEffort Pods are evicted first under node pressure.
3. It protects availability during **voluntary** disruptions (drain, upgrades). It does not prevent node crashes or forced deletion; involuntary disruptions are not governed by PDBs.

</details>

---

Next: [12 - Hiring More When Busy](12-autoscaling.md)
