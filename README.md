# The Kubernetes Kingdom

> Learn Kubernetes from zero, explained like you are 10 years old, practised like you are training for a real job.

This is a complete, hands-on Kubernetes course. Every idea is a story about a castle kingdom, and every story ends with real `kubectl` on a real cluster. No slides. No copy-paste homework. You learn by building, breaking, and fixing.

If you already built big platforms with Terraform, Helm, and observability stacks, this course fills the gap those tools hid: the raw objects, the control loops, the failures, and the "why".

---

## The promise

By the end you will be able to:

- Explain every common Kubernetes object without hand-waving.
- Write Pod, Deployment, Service, Ingress, ConfigMap, Secret, PVC, StatefulSet, Job, CronJob, HPA, RBAC, and NetworkPolicy YAML from memory.
- Debug any broken Pod with `get -> describe -> events -> logs` in under five minutes.
- Understand what Helm, Kustomize, CRDs, and Operators actually do under the hood.
- Look at your `cdc_observability_platform` and `k8s-otel-observability-lab` repos and know exactly what Terraform deployed.

---

## The kingdom map

```mermaid
flowchart TB
    subgraph Kingdom["The Cluster (the whole kingdom)"]
        subgraph Court["Control Plane (royal court)"]
            API["kube-apiserver<br/>front gate"]
            ETCD["etcd<br/>memory book"]
            SCHED["scheduler<br/>matchmaker"]
            CTRL["controller-manager<br/>caretaker"]
        end

        subgraph N1["Node 1 (castle)"]
            KUBELET1["kubelet<br/>castle manager"]
            PODS1["Pods<br/>little houses"]
        end
        subgraph N2["Node 2 (castle)"]
            KUBELET2["kubelet<br/>castle manager"]
            PODS2["Pods<br/>little houses"]
        end

        API <--> ETCD
        SCHED --> API
        CTRL --> API
        KUBELET1 --> API
        KUBELET2 --> API
    end

    USER["You with kubectl"] --> API
```

- **Cluster** = the kingdom.
- **Nodes** = castles that run the work.
- **Control plane** = the royal court that decides what should happen.
- **Pods** = little houses where containers (workers) live.
- **Services, Ingress** = how visitors find and reach the workers.
- **etcd** = the royal memory book (the only place state truly lives).

Every chapter adds one district to the kingdom.

---

## Who this is for

- A total beginner who has never run `kubectl`.
- A developer who uses Kubernetes but has never written a Pod manifest.
- Anyone whose previous learning was "run `make up` and hope".

You need basic terminal confidence (cd, ls, editing a file). You do **not** need Docker or Linux internals experience.

---

## Quick start

```bash
cd /workspaces/k8s-dojo      # or wherever this folder lives
make doctor                  # checks docker, kind, kubectl, helm
make up                      # creates a 3-node kind cluster called k8s-dojo
kubectl get nodes
```

Then start at [docs/00-setup.md](docs/00-setup.md) and work down the list in order.

Tear it all down with:

```bash
make down
```

Your cluster is disposable. Break it freely.

---

## How each chapter works

Every chapter has the same shape:

1. **The story** - the castle analogy, in kid words.
2. **Grown-up words** - the real Kubernetes names for what you just read.
3. **Your mission** - type and apply real manifests from `labs/`.
4. **Challenge** - one small twist to solve alone.
5. **Check yourself** - three questions with hidden answers.

To keep it honest: **type the YAML yourself at least once per chapter.** Reading manifests teaches you almost nothing. Typing them teaches you indentation, which is half of Kubernetes.

---

## Course map

| # | Chapter | You learn | Time |
|---|---------|-----------|------|
| 00 | [Setup](docs/00-setup.md) | Tools, cluster, kubectl basics | 45 min |
| 01 | [The Kingdom](docs/01-the-kingdom.md) | Cluster, nodes, control plane, etcd, kubelet | 45 min |
| 02 | [Pods: Little Houses](docs/02-pods.md) | Pods, containers, YAML, init containers, shared volumes | 60 min |
| 03 | [Name Tags & Villages](docs/03-labels-namespaces.md) | Labels, selectors, annotations, namespaces | 40 min |
| 04 | [Hiring Bosses](docs/04-deployments.md) | Deployments, ReplicaSets, scaling, rolling updates, rollback | 60 min |
| 05 | [Guards, Chores & Alarm Clocks](docs/05-other-workloads.md) | DaemonSet, Job, CronJob | 45 min |
| 06 | [The Front Desk](docs/06-services.md) | Services, ClusterIP, NodePort, DNS, Endpoints, load balancing | 60 min |
| 07 | [The Castle Gate](docs/07-ingress.md) | Ingress, ingress-nginx, path routing | 60 min |
| 08 | [Notes & Treasure Chests](docs/08-configmaps-secrets.md) | ConfigMaps, Secrets, env vs files, hot reload | 50 min |
| 09 | [Memory Rooms & Numbered Houses](docs/09-storage-statefulsets.md) | Volumes, PV, PVC, StorageClass, StatefulSet | 75 min |
| 10 | [The Doctor](docs/10-health-probes.md) | Readiness, liveness, startup probes, traffic flow | 50 min |
| 11 | [Fitting Workers In](docs/11-scheduling.md) | Requests, limits, QoS, OOM, nodeSelector, taints, drain, PDB | 75 min |
| 12 | [Hiring More When Busy](docs/12-autoscaling.md) | metrics-server, HPA, load testing | 50 min |
| 13 | [Keys, Badges & Doors](docs/13-rbac-security.md) | ServiceAccounts, RBAC, tokens, securityContext, Pod Security | 65 min |
| 14 | [Walls](docs/14-network-policies.md) | NetworkPolicy, default deny, CNI caveat (optional boss) | 50 min |
| 15 | [New Rules & Magic Robots](docs/15-crds-operators.md) | CRDs, custom resources, controllers, operators | 45 min |
| 16 | [Recipe Boxes & Sticker Sheets](docs/16-helm-kustomize.md) | Helm charts, values, releases; Kustomize overlays | 75 min |
| 17 | [Capstone: Space Zoo](docs/17-capstone.md) | Build a mini production platform with everything | 2-3 h |
| 18 | [Graduation](docs/18-graduation.md) | What to learn next, mapping to your real repos | 20 min |
| 19 | [Bonus Districts](docs/19-bonus-concepts.md) | Quotas, priority, affinity, finalizers, etcd snapshots, and more | 60 min |

**Total: roughly 20-25 hours of focused practice including the bonus district.** At 1 chapter per day that is 3 weeks. At 3 chapters per week it is 6 weeks.

Looking for extra pain? Do the [break-fix challenges](challenges/README.md) after chapter 11. They are the closest thing to a real on-call shift.

---

## Rules of the dojo

1. **Predict before you run.** Say out loud what will happen, then run it.
2. **Break things on purpose.** A broken pod you fixed is worth ten healthy pods.
3. **Read events, not just logs.** `kubectl describe` is the most underrated tool in Kubernetes.
4. **No Helm until chapter 16.** Raw YAML first; packaging later.
5. **Recreate manifests from memory** at the end of each chapter. Struggle is the point.
6. **Reset when lost.** `make reset` gives you a clean kingdom in two minutes.

---

## Folder guide

```
k8s-dojo/
├── docs/          the course, one file per chapter
├── labs/          YAML for every hands-on mission
├── challenges/    broken things to diagnose (with solutions)
├── cheatsheets/   kubectl, glossary, troubleshooting flow
└── scripts/       cluster configs and tiny helper scripts
```

Useful extras:

- [cheatsheets/kubectl.md](cheatsheets/kubectl.md) - the commands you will actually use.
- [cheatsheets/glossary.md](cheatsheets/glossary.md) - every term, A to Z, in plain English.
- [cheatsheets/troubleshooting.md](cheatsheets/troubleshooting.md) - "Pod is broken" decision tree.
- [docs/19-bonus-concepts.md](docs/19-bonus-concepts.md) - the advanced districts: quotas, priority, affinity, finalizers, etcd snapshots, and what to learn after this course.
- [progress.md](progress.md) - tick chapters off as you go.

---

## A note for the grown-up in the room

Kubernetes is not about YAML. It is about **desired state** and **control loops**: you write down what you want, and small robots keep checking whether reality matches. Pods die and get replaced. Nodes fail and work moves. That idea is the whole book. Everything else is a detail with a long name.

Welcome to the kingdom.
