# Troubleshooting: the "something is broken" decision tree

## The golden flow

```bash
kubectl get pods -A
kubectl get pod <name> -o wide
kubectl describe pod <name>
kubectl get events -A --sort-by=.lastTimestamp | tail -30
kubectl logs <name>
kubectl logs <name> --previous
```

Rules:

- `describe` answers **why**; logs answer **what the app said**.
- Events at the bottom of `describe` are timestamped facts, not opinions.
- If the Pod never started, logs may not exist - use `describe`.
- If the Pod restarted, `logs --previous` shows the death.

## Start from the status

### Pending

The scheduler could not place the Pod. Check Events from `describe`:

| Event says | Cause | Fix |
|-----------|-------|-----|
| `insufficient cpu/memory` | requests too big for any node | lower requests or add nodes |
| `didn't match Pod's node affinity/selector` | nodeSelector/affinity too strict | label a node or relax it |
| `untolerated taint` | node taint with no toleration | add toleration or remove taint |
| `persistentvolumeclaim not found` / unbound PVC | storage not ready | fix the PVC / StorageClass |
| `no nodes available` | all nodes cordoned/unschedulable | `kubectl uncordon <node>` |

Helpful:

```bash
kubectl describe pod <name> | tail -30
kubectl get nodes
kubectl describe node <name> | grep -A5 -E 'Taints|Allocated'
kubectl get storageclass
kubectl get pvc
```

### ImagePullBackOff / ErrImagePull

The image cannot be downloaded.

```bash
kubectl describe pod <name> | grep -A5 -i events
```

Common causes: typo in image/tag, image does not exist, private registry without `imagePullSecrets`, network/DNS failure on the node, rate limits.

Fix: correct the image reference, create a pull secret, or test the image manually with Docker.

### CrashLoopBackOff

The container starts and exits, repeatedly, and Kubernetes backs off between tries.

```bash
kubectl logs <name> --previous
kubectl describe pod <name> | grep -E 'Exit Code|Last State|Reason'
```

Common causes: app configuration error, missing env/file, wrong command, permissions, dependency unavailable.

### CreateContainerConfigError

The container was never created - its inputs are broken.

```bash
kubectl describe pod <name> | grep -i -A3 config
```

Common causes: missing ConfigMap/Secret, missing key inside them, bad `valueFrom`. Create the missing object or fix the key. The kubelet retries automatically.

### Running but 0/1 READY (or CrashLoop right after start)

Readiness probe fails.

```bash
kubectl describe pod <name> | grep -A6 -i readiness
kubectl exec <name> -- sh -c 'wget -qO- http://localhost:<port>/<path>'   # if the image has wget
kubectl get endpointslices -l kubernetes.io/service-name=<svc>
```

Common causes: wrong port, wrong path, app still starting, probe timeout too short, app depends on a missing service. Remember: readiness failure does **not** restart the container.

### Liveness restarts (RESTARTS climbing)

```bash
kubectl describe pod <name> | grep -i -A3 liveness
```

Common causes: probe too aggressive, app slow at startup (add a startup probe), wrong endpoint, deadlock in app. A liveness failure kills the container even if it was serving traffic.

### OOMKilled

```bash
kubectl describe pod <name> | grep -i -B2 -A2 oom
kubectl get pod <name> -o jsonpath='{.status.qosClass}'; echo
```

The container exceeded its memory limit. Raise the limit, lower the app's memory use, or investigate a leak. CPU overuse does not cause OOM - it causes throttling.

### Evicted

The node was under pressure (memory, disk, PID). Check:

```bash
kubectl describe pod <name>
kubectl describe node <node>
kubectl get events -A --field-selector reason=Evicted
```

Temporary fix: free node resources or reschedule. Long term: requests/limits, node capacity, and Pod priority.

### Completed / Error

A Job Pod finished (`Completed`) or failed (`Error`). Read logs; check `backoffLimit`. This is normal for Jobs.

## Service has no traffic

Work outside-in:

```bash
kubectl get service <svc> -o yaml          # type, selector, port, targetPort
kubectl get pods --show-labels             # do labels match the selector?
kubectl get endpointslices -l kubernetes.io/service-name=<svc>
kubectl describe service <svc>
```

| Symptom | Likely cause |
|---------|--------------|
| Endpoints empty | selector mismatch or Pods not Ready |
| Endpoints present but curl fails | `targetPort` wrong, app not listening, NetworkPolicy |
| Works from inside, not outside | Service type / NodePort / firewall / port mapping |
| Works sometimes | readiness flapping or load balancer across bad Pods |

Test inside the cluster:

```bash
kubectl run tmp --rm -it --image=busybox:1.36 --restart=Never -- \
  wget -qO- -T 3 http://<service>
```

## Ingress problems

```bash
kubectl get ingress
kubectl describe ingress <name>
kubectl get ingressclass
kubectl get pods -n ingress-nginx
kubectl logs -n ingress-nginx -l app.kubernetes.io/component=controller --tail=50
```

| Status | Meaning |
|--------|---------|
| 404 | no matching host/path rule (or wrong Host header) |
| 503 | rule matched but backend Service has no ready Endpoints (or wrong name) |
| 502 | backend answered incorrectly (often wrong `targetPort`) |
| Connection refused | controller not running or port mapping missing |

## HPA shows `<unknown>`

```bash
kubectl describe hpa <name>
kubectl top pods
kubectl get pods -n kube-system | grep metrics-server
```

Causes: metrics-server missing/unready, missing CPU requests on the target Pods, or the metrics API is not yet available (wait 30-60s).

## PVC stuck Pending

```bash
kubectl describe pvc <name>
kubectl get storageclass
kubectl get pv
```

Causes: nonexistent `storageClassName`, no default StorageClass, no provisioner, access mode mismatch, capacity exhausted.

## Node is NotReady

```bash
kubectl get nodes
kubectl describe node <name>
kubectl get pods -n kube-system -o wide
kubectl -n kube-system logs <kubelet-related-pod>   # if accessible
```

In kind, nodes are Docker containers. Check Docker itself:

```bash
docker ps
docker logs k8s-dojo-worker
```

## DNS problems

From a Pod:

```bash
kubectl exec -it <pod> -- nslookup kubernetes.default
kubectl exec -it <pod> -- nslookup <service>
kubectl -n kube-system get pods -l k8s-app=kube-dns
kubectl -n kube-system logs -l k8s-app=kube-dns --tail=50
```

Remember the full name: `<service>.<namespace>.svc.cluster.local`. Short names only work inside the same namespace.

## Drain is stuck

```bash
kubectl get pdb -A
kubectl describe pdb <name>
kubectl get pods -o wide
```

A PDB is blocking eviction. Either the app cannot lose a Pod right now, or `minAvailable`/`maxUnavailable` is too strict. Do not delete PDBs in production to "unstick" a drain without understanding the availability risk.

## Last-resort toolbox

```bash
kubectl get events -A --sort-by=.lastTimestamp | tail -50
kubectl get pod <name> -o yaml | less
kubectl get deployment <name> -o yaml
kubectl debug <pod> -it --image=busybox:1.36 --target=<container>
kubectl run nettest --rm -it --image=busybox:1.36 --restart=Never -- sh
kubectl auth can-i --list
kubectl cluster-info
kubectl get --raw /readyz
```

If the API server is unreachable: check Docker/kind, the control-plane container, and your kubeconfig context. `make reset` is allowed in the dojo.
