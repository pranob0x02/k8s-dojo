# 12 - Hiring More When Busy: metrics-server and HPA

> Time: ~50 minutes | You learn: metrics-server, HorizontalPodAutoscaler, CPU targets, load testing, scale down behavior

## The story

Sometimes the shop is quiet (1 worker is enough). Sometimes it is Black Friday (10 workers are not enough). Hiring humans takes weeks. In Kubernetes a **HorizontalPodAutoscaler (HPA)** is the manager who watches the crowd and hires or fires workers automatically.

To hire intelligently, the manager needs a **measuring stick**. Kubernetes does not ship one by default. We install **metrics-server**, which collects CPU and memory usage from every Pod.

## Your mission 1: install the measuring stick

```bash
make metrics
```

This installs metrics-server and adds `--kubelet-insecure-tls` (needed in kind because of self-signed kubelet certificates), then runs `kubectl top nodes`.

Verify:

```bash
kubectl top nodes
kubectl top pods -n kube-system
```

If `top` says "Metrics API not available", wait 30 seconds and try again.

## Your mission 2: deploy the app and its manager

```bash
cat labs/12-autoscaling/hpa.yaml
kubectl apply -f labs/12-autoscaling/hpa.yaml
kubectl get deployment,pods,service,hpa
kubectl get hpa -w
```

The HPA wants average CPU to stay near **50% of the Pod's request** (200 millicores), with a minimum of 1 and a maximum of 5 Pods.

In a second terminal, generate load:

```bash
kubectl apply -f labs/12-autoscaling/load.yaml
kubectl get pods -l app=load-generator --watch
```

Now watch the show:

```bash
kubectl top pods
kubectl get hpa php-apache -w
kubectl get pods -l app=php-apache -w
```

The CPU goes above target, the HPA increases `REPLICAS`, and new Pods appear. Depending on your machine this can take 1-3 minutes. Press `Ctrl+C` when you have seen it scale.

Stop the load:

```bash
kubectl delete -f labs/12-autoscaling/load.yaml
kubectl get hpa php-apache -w
```

The HPA scales back down. We set `stabilizationWindowSeconds: 30` so you do not have to wait the default 5 minutes.

## How the HPA decides

Roughly:

```
desiredReplicas = ceil( currentReplicas * currentCPU / targetCPU )
```

Example: 2 Pods at 90% CPU with a 50% target -> `ceil(2 * 90/50) = 4` Pods.

Requirements for CPU-based HPA:

1. An HPA object with `scaleTargetRef` pointing at a Deployment/StatefulSet.
2. **CPU requests set on the containers** (utilization is a percentage of the request).
3. metrics-server running and healthy.
4. Time: HPA checks every ~15 seconds, and scale-up has cooldowns.

If the HPA shows `<unknown>` for targets, run:

```bash
kubectl describe hpa php-apache
```

The Events section tells you what is missing (usually metrics or requests).

## HPA vs VPA vs Cluster Autoscaler

| Tool | What it changes | Castle story |
|------|-----------------|--------------|
| **HPA** | Number of Pods | Hire more workers |
| **VPA** | CPU/memory requests of Pods | Give each worker a bigger lunchbox |
| **Cluster Autoscaler** | Number of nodes | Build more castles (not available in kind) |

## Challenge

1. Change the HPA target to `20` instead of `50`. Run the load again and count how many Pods you get.
2. Set `minReplicas: 2` and verify the HPA keeps 2 Pods even with no traffic.
3. Remove the CPU request from the Deployment and see the HPA become unable to compute utilization. Restore it.

Clean up:

```bash
kubectl delete -f labs/12-autoscaling/
```

Keep metrics-server; it is useful and harmless.

## Check yourself

1. Why does CPU-based HPA need `resources.requests.cpu` to be set?
2. What does `<unknown>` in the HPA TARGETS column mean?
3. Which autoscaler changes the number of nodes?

<details>
<summary>Show answers</summary>

1. Utilization is calculated as a percentage of the request. Without a request, there is no denominator, so the HPA cannot compute a target.
2. The HPA cannot read the metric (metrics-server missing/unready, or no CPU request on the Pods).
3. Cluster Autoscaler (or a cloud provider's node autoscaler). HPA changes Pods, VPA changes requests/limits.

</details>

---

Next: [13 - Keys, Badges & Doors](13-rbac-security.md)
