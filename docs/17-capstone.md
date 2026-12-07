# 17 - Capstone: Space Zoo

> Time: 2-3 hours | You build: a small production-style app using almost everything from the course

## The story

The kingdom wants a **Space Zoo**. Visitors enter through the castle gate, meet the zoo robot, watch the space otters get fed on a schedule, and all of it must survive crashes, scale when busy, and expose only the right doors.

You will build this from `labs/17-capstone/manifests.yaml` and then operate it like an on-call engineer.

```mermaid
flowchart LR
    Visitor --> Gate["Ingress zoo-gate"]
    Gate -->|/| Web["zoo-web<br/>nginx x2"]
    Gate -->|/api| API["zoo-api<br/>whoami x2"]
    Cron["CronJob feeding-time<br/>every minute"] --> DB[("zoo-db<br/>Postgres + PVC")]
    Web -->|page from| CM["ConfigMap zoo-html"]
    DB -->|password from| SEC["Secret zoo-db"]
    HPA["HPA zoo-web"] --> Web
    PDB["PDB zoo-web"] --> Web
```

Before you start, make sure the extras are installed:

```bash
make ingress      # chapter 07
make metrics      # chapter 12 (optional but recommended for the HPA)
```

## Your mission 1: raise the zoo

```bash
cat labs/17-capstone/manifests.yaml
kubectl apply -f labs/17-capstone/manifests.yaml
kubectl -n zoo get all
kubectl -n zoo get ingress,configmap,secret,pvc,hpa,pdb
```

Wait for everything to become Ready:

```bash
kubectl -n zoo wait --for=condition=Available deployment/zoo-web deployment/zoo-api --timeout=180s
kubectl -n zoo wait --for=condition=Ready pod/zoo-db-0 --timeout=180s
kubectl -n zoo get pods
```

Visit the zoo:

```bash
curl http://localhost/
curl http://localhost/api
```

You should get the Space Zoo page on `/` and the `whoami` robot output on `/api`.

## Your mission 2: check every district

Work through this checklist and read the evidence for each one:

```bash
# 1. Services + Endpoints (chapter 06)
kubectl -n zoo get services
kubectl -n zoo get endpointslices

# 2. Ingress routing (chapter 07)
kubectl -n zoo describe ingress zoo-gate

# 3. ConfigMap page + SQL init (chapter 08)
kubectl -n zoo get configmap zoo-html zoo-sql -o yaml | head -40

# 4. Secret (chapter 08)
kubectl -n zoo get secret zoo-db -o jsonpath='{.data.POSTGRES_PASSWORD}' | base64 -d; echo

# 5. Storage (chapter 09)
kubectl -n zoo get pvc
kubectl -n zoo get statefulset zoo-db

# 6. Probes (chapter 10)
kubectl -n zoo describe deployment zoo-web | grep -A6 -E 'Readiness|Liveness'

# 7. Resources + PDB (chapter 11)
kubectl -n zoo get pod -l app=zoo-web -o jsonpath='{.items[0].status.qosClass}'; echo
kubectl -n zoo get pdb

# 8. Autoscaling (chapter 12)
kubectl -n zoo get hpa
kubectl -n zoo describe hpa zoo-web

# 9. RBAC badge (chapter 13)
kubectl auth can-i --list -n zoo --as=system:serviceaccount:zoo:zoo-monitor
kubectl auth can-i delete secrets -n zoo --as=system:serviceaccount:zoo:zoo-monitor
```

## Your mission 3: feed the otters (CronJob)

The CronJob runs every minute and inserts a row into Postgres. Wait 1-2 minutes, then:

```bash
kubectl -n zoo get cronjobs,jobs,pods
kubectl -n zoo exec -it zoo-db-0 -- psql -U postgres -c \
  "SELECT animal, food, fed_at FROM feedings ORDER BY id DESC LIMIT 5;"
```

Notice the Job and its Pod appear, finish, and disappear from the active list. If the table is empty, check the feeder logs:

```bash
kubectl -n zoo logs -l app=feeding-time --tail=50
```

## Your mission 4: chaos drills

Do these in order, and predict what will happen before running each one.

**Drill A - the page must change without a rebuild**

```bash
kubectl -n zoo patch configmap zoo-html --type merge -p \
  '{"data":{"index.html":"<h1>The otters have taken over!</h1>"}}'
```

Wait up to a minute (mounted ConfigMap sync), then `curl http://localhost/`. No restart, no new image.

**Drill B - break readiness, watch the gate fail**

```bash
kubectl -n zoo patch deployment zoo-web --type=strategic -p \
  '{"spec":{"template":{"spec":{"containers":[{"name":"web","readinessProbe":{"httpGet":{"port":81}}}]}}}}'
```

Wait, then `curl http://localhost/`. You should get a 503 from the gate once all web Pods become unready. Fix it by re-applying the manifest.

**Drill C - kill the database Pod**

```bash
kubectl -n zoo delete pod zoo-db-0
sleep 5
kubectl -n zoo wait --for=condition=Ready pod/zoo-db-0 --timeout=180s
kubectl -n zoo exec -it zoo-db-0 -- psql -U postgres -c "SELECT count(*) FROM feedings;"
```

Same name, same PVC, same data.

**Drill D - scale under load (optional)**

```bash
kubectl -n zoo get hpa zoo-web
kubectl run -n zoo load --image=busybox:1.36 --restart=Never -- \
  sh -c 'while true; do wget -q -O- http://zoo-web >/dev/null; done'
kubectl -n zoo get hpa zoo-web -w
```

Scale targets depend on CPU and metrics. Watch for a minute, then delete the load Pod:

```bash
kubectl -n zoo delete pod load
```

## Your mission 5: move day

Pretend a node must be upgraded while the zoo stays open:

```bash
kubectl -n zoo get pods -o wide
kubectl drain k8s-dojo-worker --ignore-daemonsets --delete-emptydir-data --timeout=90s
kubectl -n zoo get pods -o wide
kubectl uncordon k8s-dojo-worker
```

The PDB keeps at least one web Pod available. Postgres uses local storage tied to its node, so after eviction it may stay Pending until you uncordon that node. That is a real trade-off of local-path storage. Read the events; this is real cluster life.

## Grading checklist

- [ ] `curl localhost/` shows the Space Zoo page
- [ ] `curl localhost/api` shows the whoami robot
- [ ] `kubectl -n zoo get pvc` shows a Bound claim for the database
- [ ] Deleting `zoo-db-0` does not lose data
- [ ] Changing `zoo-html` updates the page without a redeploy
- [ ] Breaking `zoo-web` readiness gives a 503 at the gate, and fixing it restores service
- [ ] The CronJob inserts rows every minute
- [ ] The `zoo-monitor` badge can read Pods but not secrets
- [ ] I can explain every object in `manifests.yaml` without looking at the docs

## Cleanup

Deleting the namespace deletes everything inside it, including PVCs and data:

```bash
kubectl delete namespace zoo
```

## Check yourself

1. Which objects in the capstone are namespaced, and which (if any) are cluster-scoped?
2. Trace one request from `curl http://localhost/api` to the container that answers it.
3. Which single object would you change to give the zoo a new hostname, and which to give it more replicas at peak?

<details>
<summary>Show answers</summary>

1. Everything in the manifest is namespaced (Namespace itself is cluster-scoped; Ingress, HPA, PDB, StatefulSet, Deployments, Services, ConfigMaps, Secret, SA, Role, RoleBinding, CronJob all live in the namespace).
2. localhost:80 -> host port mapping -> ingress-nginx controller -> Ingress rule `/api` -> Service `zoo-api` -> Endpoints -> one `zoo-api` Pod -> `whoami` on port 80 -> response back through the gate.
3. A new hostname is an Ingress rule (`host:`). More peak replicas is the HPA `maxReplicas` (or the Deployment replica count if you are not using HPA).

</details>

---

Next: [18 - Graduation](18-graduation.md)
