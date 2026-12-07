# Boss fights: break-fix challenges

These are deliberately broken manifests. Each one represents a real failure you will meet in production. Your job: find the cause using only `kubectl`, fix it, and explain why it broke.

Do these after chapter 11 (you need Services, probes, resources, and PVCs).

## How to play

1. Apply the shared namespace once:

```bash
kubectl apply -f challenges/namespace.yaml
```

2. Pick a mission:

```bash
kubectl apply -f challenges/missions/01-crashloop.yaml
```

3. Diagnose it. Do not open `solutions.md` yet. Start with:

```bash
kubectl -n challenges get pods
kubectl -n challenges describe pod <name>
kubectl -n challenges get events --sort-by=.lastTimestamp
kubectl -n challenges logs <name>
kubectl -n challenges logs <name> --previous
```

4. Write down the cause in one sentence.
5. Fix it (edit the file, patch, or create the missing thing).
6. Delete the mission objects before the next one:

```bash
kubectl delete -f challenges/missions/01-crashloop.yaml
```

## The missions

| # | Mission | Symptom to recognise |
|---|---------|----------------------|
| 1 | [CrashLoopBackOff](missions/01-crashloop.yaml) | Container keeps restarting |
| 2 | [ImagePullBackOff](missions/02-imagepull.yaml) | Image cannot be pulled |
| 3 | [Pending](missions/03-pending.yaml) | Pod never gets scheduled |
| 4 | [Missing ConfigMap](missions/04-missing-config.yaml) | CreateContainerConfigError |
| 5 | [OOMKilled](missions/05-oom.yaml) | Container killed for memory |
| 6 | [Never Ready](missions/06-never-ready.yaml) | Running but 0/1 ready |
| 7 | [No Endpoints](missions/07-no-endpoints.yaml) | Service returns nothing |
| 8 | [Stuck PVC](missions/08-pvc-pending.yaml) | PVC stays Pending |

## Scoring

- 1 point: found the failing component.
- 2 points: explained the root cause in one sentence.
- 3 points: fixed it and it stayed fixed.
- Bonus: found a second, hidden problem in the same manifest.

Ten minutes per mission is a good pace. Timed practice is exactly what the CKA exam feels like.

Answers and full explanations: [solutions.md](solutions.md).

Clean up everything when done:

```bash
kubectl delete namespace challenges
```
