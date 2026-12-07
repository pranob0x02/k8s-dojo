# 18 - Graduation: you own the kingdom now

> Time: ~20 minutes | You learn: what you covered, where it lives in your real repos, what to learn next

## The whole map, one last time

| Layer | Objects | The one-sentence version |
|-------|---------|--------------------------|
| Cluster | Node, control plane, etcd, kubelet | Machines plus a royal court that stores wishes and reconciles reality |
| Workloads | Pod, ReplicaSet, Deployment, DaemonSet, StatefulSet, Job, CronJob | Houses, bosses, guards, numbered houses, chores, alarm clocks |
| Networking | Service, Endpoints, Ingress, NetworkPolicy | Stable front desks, a castle gate, and walls |
| Configuration | ConfigMap, Secret | Notes and (weakly) locked chests |
| Storage | emptyDir, PV, PVC, StorageClass | Temporary shelves and real storage rooms |
| Health | Probes, PDB | Doctors and lifeboats |
| Scheduling | Requests, limits, QoS, taints, affinity | Fitting workers into castles fairly |
| Scaling | metrics-server, HPA, VPA, Cluster Autoscaler | Hire workers, resize lunchboxes, build castles |
| Security | ServiceAccount, Role, ClusterRole, PSA, securityContext | Badges, doors, and safer workers |
| Extensibility | CRD, controller, operator | New rules and magic robots |
| Packaging | Helm, Kustomize | Recipe boxes and sticker sheets |

## Where this lives in your own repos

You have already built impressive things. Now you can see under the floorboards:

| Thing you learned | In `cdc_observability_platform` | In `k8s-otel-observability-lab` |
|-------------------|--------------------------------|----------------------------------|
| kind cluster + port mappings | `modules/kind-cluster` (NodePort `30820 -> 8200`, etc.) | `modules/kind-cluster` |
| Namespaces + ServiceAccounts | `security`, `streaming`, `observability`, `lakehouse` | per-microservice ServiceAccounts |
| Jobs | `pgbench` load `kubernetes_job` | - |
| Deployments + Services | PostgreSQL, Debezium, Redpanda, Grafana | Online Boutique microservices |
| DaemonSets | Promtail on every node | Alloy and Beyla with hostPath/privileged settings |
| Secrets | Vault + External Secrets Operator | Vault + ESO per service |
| CRDs | `ServiceMonitor`, `PrometheusRule` | `ServiceMonitor`, `PrometheusRule`, `ExternalSecret` |
| Helm under Terraform | kube-prometheus-stack, Loki, Vault | LGTM stack, Vault, ESO |
| Stateful-ish storage | MinIO / Spark checkpoints | emptyDir backends (a known limitation) |
| Probes / resources | Mostly chart defaults | Chart defaults; tune them as an exercise |
| HPA / PDB / NetworkPolicy | Not present - add them as practice | Not present - add them as practice |

**The best next exercise:** take one layer of one repo and rebuild it with raw manifests + Kustomize, no Terraform or Helm. Then diff "what Helm added" against what you wrote. That single exercise will teach more than another tutorial.

## Your final exam (no notes)

Explain each of these to a friend, out loud, in under 30 seconds:

1. Why a Service survives Pod replacements.
2. What readiness does that liveness does not.
3. Why a StatefulSet keeps its data and a Deployment usually does not.
4. What a PodDisruptionBudget protects, and what it does not.
5. What a CRD is missing until a controller arrives.
6. What Helm's `helm rollback` actually does.
7. Why NetworkPolicy depends on the CNI.
8. What etcd stores and why backups matter.

If any answer feels shaky, revisit that chapter and its challenge. That is your map of weak spots.

## What to learn next, in order

1. **CKA (Certified Kubernetes Administrator) syllabus.** You have covered most of it. The exam adds speed, `kubeadm`, etcd backup/restore, and troubleshooting under time pressure. Use killer.sh practice exams.
2. **Cluster internals.** Build a cluster with `kubeadm` or do Kelsey Hightower's *Kubernetes the Hard Way* once. Learn certificates, static Pods, kubeconfig, and the API server flow.
3. **etcd backup and restore.** Take a snapshot at 3am, restore it, and prove it. This is the "have you ever really run a cluster" test.
4. **GitOps.** Argo CD or Flux: desired state in Git, a robot reconciles the cluster. It is chapter 01's loop applied to your whole repo.
5. **Operators.** Write a small one with Go (kubebuilder) or Python (kopf). You already know the pattern from chapter 15.
6. **Networking deep dive.** Cilium/eBPF, Gateway API, service mesh (Istio/Linkerd), DNS debugging, and CNI internals.
7. **Security.** cert-manager, OPA/Kyverno, image signing, admission controllers, supply chain, and real secret management (you already use Vault).
8. **Scale and reliability.** Priority classes, node autoscaling, multi-cluster, cost awareness, SLOs on top of Kubernetes.

## Study habits that actually work

- **Rebuild from memory.** The capstone should take 2 hours the first time and 30 minutes the third time.
- **Break something every practice session.** Run the challenges with a timer. Diagnose, fix, write one sentence about the cause.
- **Read `kubectl describe` and Events before Googling.** Most answer is already there.
- **Keep a failure journal.** One page per incident: symptom, diagnosis, fix, prevention. This becomes your interview superpower.
- **Teach it.** Explain a chapter to someone (or a rubber duck). Gaps become obvious immediately.

## One last story

A kingdom is not its castles. It is the promise that when a house falls, another is built; when a worker gets sick, the doctor notices; when the crowd grows, more workers are hired. Kubernetes is just a very literal machine for keeping promises.

You now know how to make those promises, inspect them, break them, and fix them.

Go build a kingdom.

---

Back to the [course map](../README.md), or continue to the [Bonus Districts](19-bonus-concepts.md).
