# 19 - Bonus districts: concepts worth knowing

> Time: ~60 minutes | Prerequisite: chapters 01-17

The main course covers the concepts you will use every day. This appendix is a quick tour of the remaining districts: quotas, priority, richer scheduling, storage details, finalizers, and a few "grown-up" topics you will meet in real clusters.

Do these in order or cherry-pick. Each section is a small, self-contained drill.

## 1. ResourceQuota and LimitRange: village budgets

A **ResourceQuota** caps the total resources a namespace may consume. A **LimitRange** sets defaults and min/max for individual Pods/containers.

```bash
kubectl create namespace budget-lab
kubectl label namespace budget-lab pod-security.kubernetes.io/enforce=baseline
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: ResourceQuota
metadata:
  name: village-budget
  namespace: budget-lab
spec:
  hard:
    pods: "3"
    requests.cpu: "500m"
    requests.memory: 512Mi
    services: "2"
---
apiVersion: v1
kind: LimitRange
metadata:
  name: default-limits
  namespace: budget-lab
spec:
  limits:
    - type: Container
      defaultRequest:
        cpu: 50m
        memory: 64Mi
      default:
        cpu: 200m
        memory: 128Mi
EOF
kubectl -n budget-lab describe resourcequota village-budget
kubectl -n budget-lab describe limitrange default-limits
```

Now try to exceed the budget:

```bash
kubectl -n budget-lab create deployment too-many --image=nginx:1.27-alpine --replicas=4
kubectl -n budget-lab get deployment too-many
kubectl -n budget-lab get pods
kubectl -n budget-lab get events --sort-by=.lastTimestamp | tail -10
```

You should see only 3 Pods. The ReplicaSet is forbidden from creating the fourth. Delete the namespace when done:

```bash
kubectl delete namespace budget-lab
```

**Why it matters:** quotas protect a shared cluster from one team eating everything, and LimitRange stops Pods with no requests/limits from sneaking in.

## 2. PriorityClass and preemption: VIP workers

A **PriorityClass** gives Pods a rank. When a node is full, the scheduler may **preempt** (evict) lower-priority Pods to make room for a higher-priority one.

```bash
kubectl apply -f - <<'EOF'
apiVersion: scheduling.k8s.io/v1
kind: PriorityClass
metadata:
  name: vip
value: 1000000
globalDefault: false
description: "VIP workloads"
EOF
kubectl get priorityclass
```

Use it in a Pod or Deployment with `spec.template.spec.priorityClassName: vip`. Preemption only happens when a Pod cannot be scheduled and a lower-priority Pod can be removed to make room. On a quiet dojo cluster you will not see it, but you will see the class in `kubectl describe pod <name>`.

**Why it matters:** system components and critical workloads should not be evicted by a random batch job.

Clean up:

```bash
kubectl delete priorityclass vip
```

## 3. Affinity, anti-affinity, topology spread

`nodeSelector` is the simple version. The rich tools are:

- `nodeAffinity` - required/preferred node labels.
- `podAffinity` / `podAntiAffinity` - place Pods near or far from other Pods.
- `topologySpreadConstraints` - keep replicas evenly spread across nodes/zones.

Try even spreading with the existing `survivor` pattern:

```bash
kubectl create deployment spread --image=nginx:1.27-alpine --replicas=4
kubectl patch deployment spread -p '{"spec":{"template":{"spec":{"topologySpreadConstraints":[{"maxSkew":1,"topologyKey":"kubernetes.io/hostname","whenUnsatisfiable":"DoNotSchedule","labelSelector":{"matchLabels":{"app":"spread"}}}]}}}}'
kubectl delete pods -l app=spread
kubectl get pods -l app=spread -o wide --watch
kubectl delete deployment spread
```

**Why it matters:** a Deployment may happily put all replicas on one node. Spreading limits the blast radius of a node failure.

## 4. Service details you have not met yet

**ExternalName** - a DNS alias with no proxy:

```bash
kubectl create service externalname example --external-name=example.com
kubectl get service example -o yaml | grep -A2 externalName
kubectl run dns-test --rm -it --image=busybox:1.36 --restart=Never -- nslookup example
kubectl delete service example
```

**Headless Service** - `clusterIP: None`; DNS returns Pod IPs directly instead of a virtual IP (used by StatefulSets, chapter 09).

**Endpoints vs EndpointSlices** - EndpointSlices are the modern, scalable version. `kubectl get endpoints` still exists for now but is deprecated; prefer `endpointslices`.

**Service without a selector** - you can manage Endpoints manually (rare, for external backends or legacy migration).

## 5. Storage details: access modes and reclaim policy

Access modes:

| Mode | Meaning |
|------|---------|
| `ReadWriteOnce` (RWO) | one **node** may mount it read-write |
| `ReadOnlyMany` (ROX) | many nodes read-only |
| `ReadWriteMany` (RWX) | many nodes read-write (needs shared storage) |
| `ReadWriteOncePod` (RWOP) | exactly one **Pod** may mount it (newer clusters) |

Reclaim policies on a PV: `Retain`, `Delete`, `Recycle` (deprecated). With dynamic provisioning, the StorageClass often sets `reclaimPolicy: Delete`, meaning deleting the PVC deletes the underlying volume. Check yours:

```bash
kubectl get storageclass standard -o yaml | grep -E 'reclaimPolicy|provisioner'
kubectl get pv
```

**Why it matters:** the same PVC can behave completely differently on a cloud disk, NFS, or local-path volume.

## 6. Finalizers, ownerReferences, and garbage collection

When you delete a Deployment, its ReplicaSet and Pods disappear. That is **garbage collection** via `ownerReferences`:

```bash
kubectl create deployment chain --image=nginx:1.27-alpine
kubectl get pods -l app=chain -o jsonpath='{.items[0].metadata.ownerReferences}'; echo
kubectl delete deployment chain
kubectl get pods -l app=chain
```

A **finalizer** is the opposite lock: an object with a finalizer cannot fully disappear until a controller removes it. This is how operators clean up external resources (load balancers, cloud disks) before letting go.

```bash
kubectl get pvc -A -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.metadata.finalizers}{"\n"}{end}'
```

**Why it matters:** stuck namespaces and stuck PVCs are almost always finalizers waiting for a controller that is gone or broken. Do not blindly remove finalizers in production.

## 7. Image pull secrets

Private registries need credentials:

```bash
kubectl create secret docker-registry regcred \
  --docker-server=registry.example.com \
  --docker-username=me \
  --docker-password=secret \
  --docker-email=me@example.com
```

Then reference it:

```yaml
spec:
  imagePullSecrets:
    - name: regcred
```

or attach it to a ServiceAccount (`imagePullSecrets` field). Never put registry passwords in Pod YAML.

```bash
kubectl delete secret regcred
```

## 8. Server-side apply and field ownership

Modern clusters use **server-side apply** to track which "field manager" owns each field:

```bash
kubectl apply --server-side -f labs/04-deployments/deployment.yaml
kubectl get deployment web -o yaml | grep -A20 managedFields | head -30
kubectl apply --server-side --field-manager=me -f labs/04-deployments/deployment.yaml
```

**Why it matters:** conflicts in GitOps and operators often come from two managers writing the same field. `--server-side` makes ownership explicit.

## 9. etcd snapshot (kind edition)

The whole kingdom's memory lives in etcd. A snapshot is the most important backup you can take:

```bash
kubectl -n kube-system exec etcd-k8s-dojo-control-plane -- sh -c '
  ETCDCTL_API=3 etcdctl \
    --endpoints=https://127.0.0.1:2379 \
    --cacert=/etc/kubernetes/pki/etcd/ca.crt \
    --cert=/etc/kubernetes/pki/etcd/server.crt \
    --key=/etc/kubernetes/pki/etcd/server.key \
    snapshot save /var/lib/etcd/dojo-snapshot.db
'
docker cp k8s-dojo-control-plane:/var/lib/etcd/dojo-snapshot.db ./dojo-snapshot.db
ls -lh dojo-snapshot.db
```

Restoring is a cluster-surgery exercise; read the official guide before trying it on anything real: https://kubernetes.io/docs/tasks/administer-cluster/configure-upgrade-etcd/#restoring-an-etcd-cluster

**Why it matters:** losing etcd without a snapshot means recreating the entire cluster, not just reinstalling an app.

## 10. What we did not cover (and where to go)

| Topic | Why it matters | First step |
|-------|----------------|-----------|
| Gateway API | The successor to Ingress | Install a Gateway controller, compare routes |
| Service mesh (Istio/Linkerd) | mTLS, retries, traffic shifting | Try Linkerd on kind |
| Cilium/eBPF | Advanced networking and policy | https://docs.cilium.io |
| kubeadm | Building clusters by hand | https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/ |
| Autoscalers for nodes | Scale the cluster itself | Cluster Autoscaler / Karpenter docs |
| GitOps | Reconcile manifests from Git | Argo CD or Flux |
| Admission webhooks | Enforce custom policy | Kyverno or OPA Gatekeeper |
| Multi-cluster | Failover/regions | Cluster API, Fleet, or Argo CD |

Finish the [graduation chapter](18-graduation.md) when you are ready. This appendix is a map of the next mountains, not a checklist you must climb today.
