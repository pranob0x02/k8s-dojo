# Boss fight solutions

Do not read this until you have tried the mission and written down your own theory.

## The universal debugging flow

```bash
kubectl -n challenges get <thing>                 # 1. what state is it in?
kubectl -n challenges describe <thing>            # 2. conditions + Events at the bottom
kubectl -n challenges get events --sort-by=.lastTimestamp   # 3. cluster-wide story
kubectl -n challenges logs <pod>                  # 4. what did the app say?
kubectl -n challenges logs <pod> --previous       # 5. what did it say before it died?
```

The state names are clues:

| State | Usually means |
|-------|---------------|
| `Pending` | Scheduler cannot place it (resources, selectors, taints, PVC) |
| `ImagePullBackOff` / `ErrImagePull` | Image name/tag wrong, registry auth, network |
| `CrashLoopBackOff` | Container starts and exits with an error |
| `CreateContainerConfigError` | Referenced ConfigMap/Secret missing or bad |
| `Running 0/1` | Readiness probe failing |
| `OOMKilled` | Memory limit exceeded |
| `Evicted` | Node under pressure (disk/memory) |

---

## Mission 1: CrashLoopBackOff

**Symptom:** `crashy` restarts forever.

**Diagnose:**

```bash
kubectl -n challenges get pod crashy
kubectl -n challenges describe pod crashy
kubectl -n challenges logs crashy
kubectl -n challenges logs crashy --previous
```

**Root cause:** the container runs `exit 1`, so it always fails. Logs show "Something went wrong!" right before exit. `CrashLoopBackOff` is Kubernetes backing off between retries.

**Fix:** make the process stay alive, for example:

```yaml
command: ["sh", "-c", "echo running; sleep 3600"]
```

**Lesson:** Kubernetes restarts failed containers, but it cannot fix a broken program. Restart counts + exit codes + previous logs are the evidence.

---

## Mission 2: ImagePullBackOff

**Symptom:** Pod stuck pulling, `ImagePullBackOff`.

**Diagnose:**

```bash
kubectl -n challenges get pod typo-image
kubectl -n challenges describe pod typo-image
```

Look at Events: `Failed to pull image "nginx:1.27-alpin": ... not found`.

**Root cause:** typo in the tag: `1.27-alpin` instead of `1.27-alpine`.

**Fix:** change the tag and recreate:

```bash
kubectl -n challenges delete pod typo-image
# edit the manifest, then:
kubectl apply -f challenges/missions/02-imagepull.yaml
```

**Lesson:** `ImagePullBackOff` is a registry/name/tag/auth problem, not an application problem. The container never started.

---

## Mission 3: Pending

**Symptom:** `too-big` stays `Pending`.

**Diagnose:**

```bash
kubectl -n challenges get pod too-big
kubectl -n challenges describe pod too-big
kubectl -n challenges get events --sort-by=.lastTimestamp
```

Events say: `0/3 nodes are available: insufficient cpu`.

**Root cause:** the Pod requests `cpu: "50"` (50 CPUs). No node has that.

**Fix:** lower it to something realistic, such as `cpu: 50m`. Delete and re-apply (`requests` on an existing Pod cannot be changed in place).

**Lesson:** requests are reservations. The scheduler refuses to overcommit what does not exist. Pending is almost always a scheduling constraint.

---

## Mission 4: Missing ConfigMap

**Symptom:** `CreateContainerConfigError`.

**Diagnose:**

```bash
kubectl -n challenges describe pod needs-config
kubectl -n challenges get configmap app-config-missing
```

**Root cause:** `envFrom` references a ConfigMap that does not exist.

**Fix (two valid options):**

```bash
kubectl -n challenges create configmap app-config-missing --from-literal=APP_COLOR=blue
```

or remove the `envFrom` block. The Pod recovers on its own after you create the ConfigMap (the kubelet retries).

**Lesson:** `CreateContainerConfigError` means the container was never created because its inputs are missing. Always check referenced ConfigMaps and Secrets.

---

## Mission 5: OOMKilled

**Symptom:** `memory-hog` keeps restarting; `describe` shows `Last State: Terminated, Reason: OOMKilled`.

**Diagnose:**

```bash
kubectl -n challenges get pod memory-hog
kubectl -n challenges describe pod memory-hog
kubectl -n challenges get pod memory-hog -o jsonpath='{.status.qosClass}'; echo
```

**Root cause:** the container limit is 32 MiB but `stress` tries to allocate 200 MiB. The kernel kills it when it exceeds the cgroup limit.

**Fix:** give it a limit larger than the app needs (for example 256Mi), or make the app use less memory. The right answer depends on the app.

**Lesson:** CPU overuse is throttled; memory overuse is fatal. Limits are enforced by the kernel, not by Kubernetes politely asking.

---

## Mission 6: Never Ready

**Symptom:** Pod is `Running` but `READY 0/1`.

**Diagnose:**

```bash
kubectl -n challenges get pod never-ready
kubectl -n challenges describe pod never-ready
```

Events: `Readiness probe failed: ... connect: connection refused`. Wait, because the probe checks port 81 while nginx listens on 80.

**Root cause:** wrong readiness probe port.

**Fix:** change `port: 81` to `port: 80`. Delete and re-apply the Pod.

**Lesson:** a Running Pod is not automatically a serving Pod. Readiness decides whether traffic is sent. In a Deployment, this Pod would never enter Service Endpoints.

---

## Mission 7: No Endpoints

**Symptom:** `wget http://shop` from `shopper` fails or hangs.

**Diagnose:**

```bash
kubectl -n challenges get pods --show-labels
kubectl -n challenges get service shop -o yaml
kubectl -n challenges get endpointslices
kubectl -n challenges exec shopper -- wget -qO- -T 3 http://shop
```

**Root cause:** the Service selector is `app: web`, but the Pods have `app: web-backend`. No Endpoints, no traffic.

**Fix:** change the Service selector to `app: web-backend`, or relabel the Pods. Apply the fixed file.

**Lesson:** Services do not reference Pods by name. One wrong label = empty Endpoints = silent failure. Use `kubectl get endpointslices`.

---

## Mission 8: Stuck PVC

**Symptom:** PVC `fancy-storage` stays `Pending`.

**Diagnose:**

```bash
kubectl -n challenges get pvc
kubectl -n challenges describe pvc fancy-storage
kubectl get storageclass
```

Events mention the `fast-ssd` StorageClass not being found.

**Root cause:** the PVC asks for a StorageClass that does not exist, so no provisioner creates a PV.

**Fix:** delete the PVC and recreate it without `storageClassName` (uses the default `standard` class in kind):

```bash
kubectl -n challenges delete pvc fancy-storage
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: fancy-storage
  namespace: challenges
spec:
  accessModes: ["ReadWriteOnce"]
  resources:
    requests:
      storage: 1Gi
EOF
kubectl -n challenges get pvc
```

`storageClassName` cannot be patched after creation - another immutable-field lesson.

**Lesson:** a PVC needs a StorageClass that exists and can provision. Pending PVC blocks Pods that use it.

---

## Cleanup

```bash
kubectl delete namespace challenges
```

If you want more practice, rebuild each mission from scratch without looking at the manifest, then break a working app yourself with one change at a time.
