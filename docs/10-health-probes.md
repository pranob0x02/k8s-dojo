# 10 - The Doctor: readiness, liveness, and startup probes

> Time: ~50 minutes | You learn: probes, readiness vs liveness, traffic removal vs restart, startup budgets

## The story

Every worker in the kingdom gets visited by a **doctor**:

| Check | Question | What happens if it fails | Real name |
|-------|----------|--------------------------|-----------|
| Readiness | "Can you serve customers right now?" | Removed from the front desk (no traffic), not killed | `readinessProbe` |
| Liveness | "Are you still alive, or stuck forever?" | Container is killed and restarted | `livenessProbe` |
| Startup | "Are you still booting?" | Other probes wait; if it never succeeds, container restarts | `startupProbe` |

The key mental model:

- **Readiness controls traffic.**
- **Liveness controls restarts.**
- **Startup protects slow boots.**

Getting these confused is a classic production outage. A failing liveness probe on a healthy-but-slow app causes restart loops. A missing readiness probe sends traffic to Pods that are not ready yet.

## Your mission 1: readiness decides who gets traffic

```bash
cat labs/10-probes/probes.yaml
kubectl apply -f labs/10-probes/probes.yaml
kubectl get pods -l app=probey
```

You will see `STATUS Running` but `READY 0/1`. The Pod is running, but its readiness probe points at port **81** (on purpose), while nginx listens on 80. It is alive but "not ready to serve".

Check the front desk and the doctor's notes:

```bash
kubectl get endpointslices -l kubernetes.io/service-name=probey
kubectl describe pod -l app=probey | grep -A5 Readiness
kubectl exec client -- wget -qO- -T 3 http://probey || echo "no traffic for you"
```

The Service exists, but has no Endpoints. Now fix the manifest: open `labs/10-probes/probes.yaml` and change the readiness probe port from `81` to `80`, then:

```bash
kubectl apply -f labs/10-probes/probes.yaml
kubectl get pods -l app=probey
kubectl get endpointslices -l kubernetes.io/service-name=probey
kubectl exec client -- wget -qO- -T 3 http://probey
```

Traffic starts flowing the moment the Pod becomes Ready. No restart happened. That is readiness.

## Your mission 2: liveness decides who gets restarted

Now break the liveness probe instead. Point it at port 81:

```bash
kubectl patch deployment probey --type=strategic -p \
  '{"spec":{"template":{"spec":{"containers":[{"name":"web","livenessProbe":{"httpGet":{"port":81}}}]}}}}'
kubectl get pods -l app=probey --watch
```

After a few failed checks (default: 3 failures, 5 seconds apart), the container is killed and restarted. You will see `RESTARTS` climbing. Press `Ctrl+C`, then look at the evidence:

```bash
kubectl describe pod -l app=probey | grep -i -A3 liveness
kubectl get events --sort-by=.lastTimestamp | tail
```

Fix it by re-applying the good manifest:

```bash
kubectl apply -f labs/10-probes/probes.yaml
kubectl rollout status deployment/probey
```

## The three probe mechanisms

```yaml
# HTTP: success = status code 200-399
httpGet:
  path: /healthz
  port: 8080

# TCP: success = the port accepts a connection
tcpSocket:
  port: 5432

# Command: success = exit code 0
exec:
  command: ["cat", "/tmp/healthy"]
```

Useful knobs:

| Knob | Meaning |
|------|---------|
| `initialDelaySeconds` | wait before the first check |
| `periodSeconds` | how often to check |
| `timeoutSeconds` | how long one check may take |
| `failureThreshold` | how many failures before acting |
| `successThreshold` | how many successes to be considered healthy again |

## Startup probe: for slow starters

If an app takes 2 minutes to boot, a liveness probe can kill it before it ever gets a chance. A startup probe gives it a budget:

```yaml
startupProbe:
  httpGet:
    path: /healthz
    port: 8080
  failureThreshold: 30
  periodSeconds: 5        # 30 x 5s = up to 150s to boot
```

While the startup probe is running, liveness and readiness are disabled. Once it succeeds, they take over.

## Challenge

1. Make the liveness probe check a path that returns 404. Does that count as success or failure? (Hint: 404 is outside 200-399.)
2. Add a startup probe with a tiny `failureThreshold` (1) and `periodSeconds` (1) to a slow-starting container and watch it get restarted. Then give it a real budget.
3. Explain why `initialDelaySeconds` is a blunt tool compared with a startup probe.

Clean up:

```bash
kubectl delete -f labs/10-probes/probes.yaml
```

## Check yourself

1. Which probe removes a Pod from Service Endpoints but does not restart it?
2. Which probe restarts a container, and what is the danger of setting it too aggressively?
3. When should you use a startup probe instead of a large `initialDelaySeconds`?

<details>
<summary>Show answers</summary>

1. Readiness.
2. Liveness. Too aggressive settings (short timeout, low failureThreshold, no startup budget) cause healthy-but-slow apps to be restarted repeatedly, making outages worse.
3. When startup time varies or is long. A startup probe allows as much time as needed for boot, then hands over to fast liveness checks, instead of permanently delaying all health checks.

</details>

---

Next: [11 - Fitting Workers In](11-scheduling.md)
