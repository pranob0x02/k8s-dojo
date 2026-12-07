# 09 - Memory Rooms & Numbered Houses: volumes, PVCs, StatefulSets

> Time: ~75 minutes | You learn: emptyDir, PV, PVC, StorageClass, headless Service, StatefulSet, stable storage

## The story

A Pod's own filesystem is like a whiteboard: when the Pod dies, everything written on it is wiped. Sometimes that is fine. Sometimes it is a disaster.

The kingdom has **storage rooms**:

| Thing | Castle story |
|-------|--------------|
| **Volume** | A shelf attached to a house |
| **emptyDir** | A temporary shelf that is thrown away with the house |
| **PersistentVolume (PV)** | A real storage room, provided by the cluster |
| **PersistentVolumeClaim (PVC)** | A claim ticket: "I need 1 GiB of storage" |
| **StorageClass** | The builder who makes rooms on demand |
| **StatefulSet** | Numbered houses (db-0, db-1) that keep their name and their shelf across restarts |

The flow in a real cluster:

```
Pod -> PVC (claim ticket) -> StorageClass -> PV (real room)
```

In kind, the default StorageClass is `standard` and it can make storage rooms on demand using a local-path provisioner.

## Your mission 1: a shared temporary shelf (emptyDir)

```bash
cat labs/09-storage/storage.yaml
kubectl apply -f labs/09-storage/storage.yaml
kubectl get pods
kubectl logs shared-box -c reader
```

One container writes the date to a file every 5 seconds; the other container reads the same file. They share an `emptyDir` volume.

Now delete the Pod and recreate it:

```bash
kubectl delete pod shared-box
kubectl apply -f labs/09-storage/storage.yaml
kubectl exec shared-box -c reader -- cat /shared/log.txt
```

The shelf was thrown away with the house. Data loss. That is `emptyDir` - good for caches and scratch space, never for things you need to keep.

## Your mission 2: a real storage room (StatefulSet + PVC)

The same manifest also creates a PostgreSQL **StatefulSet** named `db`:

```bash
kubectl get statefulsets
kubectl get pods -l app=db
kubectl wait --for=condition=Ready pod/db-0 --timeout=120s
kubectl get pvc
kubectl get pv
kubectl get storageclass
```

Notice:

- The Pod is named `db-0`, not a random suffix. StatefulSet Pods are **numbered** and stable.
- The PVC is named `data-db-0` - it came from `volumeClaimTemplates`.
- The Pod's DNS name is stable too: `db-0.db.default.svc.cluster.local` (the headless Service `db` has `clusterIP: None`).

Write some data:

```bash
kubectl exec -it db-0 -- psql -U postgres -c \
  "CREATE TABLE toys (id serial primary key, name text);"
kubectl exec -it db-0 -- psql -U postgres -c \
  "INSERT INTO toys (name) VALUES ('ball'), ('rocket');"
kubectl exec -it db-0 -- psql -U postgres -c "SELECT * FROM toys;"
```

Now destroy the Pod:

```bash
kubectl delete pod db-0
sleep 5
kubectl wait --for=condition=Ready pod/db-0 --timeout=120s
kubectl get pvc
kubectl exec -it db-0 -- psql -U postgres -c "SELECT * FROM toys;"
```

The house was rebuilt, but the storage room stayed. Same name, same claim ticket, same data.

## Why StatefulSet and not Deployment?

| Need | Deployment | StatefulSet |
|------|-----------|-------------|
| Random Pod names | yes | no - stable ordinals `-0`, `-1` |
| Stable network name per Pod | no | yes, via headless Service |
| Own PVC per replica | awkward | yes, `volumeClaimTemplates` |
| Start/stop in order | no | yes (by default) |
| Good for stateless web apps | yes | overkill |
| Good for databases and queues | risky | yes |

Scaling a StatefulSet gives `db-1` its own PVC `data-db-1`. But be careful: **a StatefulSet is not database replication.** It gives each Pod identity and storage; making Postgres replicas actually replicate is a separate job. Real production databases often run via Operators (chapter 15).

## Cleanup (read this carefully)

```bash
kubectl delete -f labs/09-storage/storage.yaml
kubectl get pvc
```

The StatefulSet is gone but the PVCs **remain on purpose**. Kubernetes does not delete your data just because you deleted the app. Delete them explicitly:

```bash
kubectl delete pvc -l app=db
kubectl get pv
```

This may take up to 30 seconds: the PVC has a protection finalizer while the old Pod is still terminating. This is a safety feature you will appreciate the first time you delete the wrong thing.

## Challenge

1. Scale the StatefulSet to 2 replicas. Observe `db-1`, its PVC, and its DNS name. Then scale back to 1 and check what happens to `db-1`'s PVC.
2. Create a PVC with `storageClassName: fast-ssd` (which does not exist) and watch it stay `Pending`. Describe it and read the event. Delete it.
3. Try mounting the same PVC into two Pods at the same time and see why `ReadWriteOnce` matters.

## Check yourself

1. What is the difference between a PV and a PVC?
2. Why did the Postgres data survive deleting `db-0`?
3. Why does a StatefulSet need a headless Service?

<details>
<summary>Show answers</summary>

1. A PV is the actual piece of storage in the cluster. A PVC is a request/claim for storage that binds to a PV (often dynamically created via a StorageClass).
2. The PVC `data-db-0` stayed bound to its PV. The new `db-0` mounted the same PVC, so it saw the same data.
3. It gives each Pod a stable DNS identity (`db-0.db...`, `db-1.db...`) instead of a single load-balanced Service IP, which stateful applications need to find each other reliably.

</details>

---

Next: [10 - The Doctor](10-health-probes.md)
