# Glossary: every word, in plain English

## A

- **Admission controller** - A gatekeeper in the API server that can inspect or change objects *after* authentication and before they are saved (used for policy, defaults, mutations).
- **Affinity / anti-affinity** - Rules that attract Pods to nodes or to each other (affinity), or push them apart (anti-affinity). Stronger and more expressive than `nodeSelector`.
- **Annotation** - A sticky note of metadata for humans and tools. Not used for selection.
- **API server** - The front gate of the control plane. Every `kubectl` request goes through it.
- **etcd** - The royal memory book. A key-value store holding all cluster state.

## C

- **CNI (Container Network Interface)** - The plugin that builds Pod networking. Also enforces NetworkPolicy (if it supports it).
- **Cluster** - The whole kingdom: control plane plus nodes.
- **ClusterRole / ClusterRoleBinding** - Permissions and bindings that apply cluster-wide, not to one namespace.
- **ConfigMap** - A note with configuration data, injected as env vars or files.
- **Container** - A single packaged process (app + dependencies) started from an image.
- **Container runtime** - The software that actually runs containers (containerd, CRI-O). The kubelet talks to it.
- **Control plane** - API server + etcd + scheduler + controller manager. The royal court.
- **Controller** - A loop that watches objects and moves actual state toward desired state.
- **CRD (CustomResourceDefinition)** - Teaches Kubernetes a new object type.
- **CronJob** - Runs a Job on a schedule.
- **CSI (Container Storage Interface)** - The plugin that provides storage volumes from a storage system.

## D

- **DaemonSet** - Runs exactly one copy of a Pod on every matching node.
- **Deployment** - Manages ReplicaSets and Pods, enables rolling updates, rollback, and scaling.
- **Desired state** - What you asked for in YAML. Kubernetes keeps reconciling reality to match.
- **DNS** - Every Service gets a name like `api.default.svc.cluster.local`; Pods also get DNS entries.
- **Drain** - Safely evict Pods from a node (respecting PDBs) before maintenance.

## E

- **EndpointSlice / Endpoints** - The current list of Pod IPs behind a Service. Empty Endpoints = no traffic.
- **Eviction** - Removing Pods from a node, voluntarily (drain) or under pressure (memory/disk). QoS class affects the order.

## F

- **Finalizer** - A marker that blocks deletion of an object until a controller finishes cleanup.

## H

- **Helm** - A package manager/templating tool. Charts produce manifests; releases track installs and rollbacks.
- **HPA (HorizontalPodAutoscaler)** - Adds or removes Pod replicas based on metrics such as CPU.

## I

- **Image** - The blueprint for a container (`nginx:1.27-alpine`).
- **Init container** - A setup container that must finish successfully before the main containers start.
- **Ingress** - Rules for routing external HTTP(S) traffic to Services. Needs an ingress controller.
- **Ingress controller** - The software (nginx, Traefik, etc.) that enforces Ingress rules.

## J

- **Job** - Runs a Pod until it completes successfully; retries on failure.

## K

- **kubelet** - The castle manager on each node. Starts Pods and reports status.
- **kube-proxy** - Implements Service networking rules (iptables/IPVS) on each node.
- **Kustomize** - Applies overlays/patches to plain YAML without templating. Built into `kubectl -k`.

## L

- **LimitRange** - Per-namespace defaults and min/max for Pod/container resources.

- **Label** - A key/value name tag used by selectors to find objects.
- **Limit** - The maximum CPU/memory a container may use. Memory over-limit is OOMKilled; CPU over-limit is throttled.
- **Liveness probe** - "Are you alive?" If it fails, the container is restarted.
- **LoadBalancer** - A Service type that requests an external load balancer from the cloud.

## M

- **metrics-server** - A component that provides CPU/memory usage metrics to `kubectl top` and the HPA.

## N

- **Namespace** - A virtual village for grouping and isolating names (and permissions). Not network isolation by itself.
- **NetworkPolicy** - Firewall rules for Pods, enforced by the CNI.
- **Node** - A machine (VM or physical) in the cluster.
- **NodePort** - A Service type that opens a port (30000-32767) on every node.

## O

- **Operator** - A controller with domain knowledge (databases, monitoring stacks) that manages complex apps via CRDs.

## P

- **Pod** - The smallest deployable unit: one or more containers sharing a network and volumes.
- **Pod Security Admission (PSA)** - Namespace-level rules limiting what Pods may do (privileged, root, host access).
- **Preemption** - Evicting lower-priority Pods so a higher-priority Pod can be scheduled.
- **PriorityClass** - A named priority value for Pods, used for scheduling and preemption.
- **PodDisruptionBudget (PDB)** - Guarantees a minimum number of available Pods during voluntary disruptions.
- **Probe** - A health check: readiness, liveness, or startup.
- **PV (PersistentVolume)** - A real piece of cluster storage.
- **PVC (PersistentVolumeClaim)** - A request for storage that binds to a PV.

## Q

- **QoS class** - Eviction priority derived from requests/limits: Guaranteed, Burstable, BestEffort.

## R

- **RBAC** - Role-Based Access Control: who may do what, where.
- **Readiness probe** - "Can you serve traffic now?" If it fails, the Pod is removed from Endpoints but not restarted.
- **Reconcile** - Compare desired and actual state, then act. The core loop of Kubernetes.
- **ReplicaSet** - Keeps a specific number of matching Pods alive. Usually managed by a Deployment.
- **Request** - Reserved CPU/memory used by the scheduler to place a Pod.
- **ResourceQuota** - A cap on the total resources a namespace may consume.
- **Role / RoleBinding** - Namespaced permissions, and the binding that gives them to a subject.
- **Rolling update** - Replace Pods gradually, keeping the app available.

## S

- **Secret** - An object for sensitive data. Base64-encoded, not encrypted by default.
- **Selector** - A query over labels, used by Services, Deployments, etc.
- **Service** - A stable virtual IP + DNS name in front of matching Pods.
- **ServiceAccount** - An identity/badge for Pods and automation, not humans.
- **Sidecar** - An extra container in the Pod that supports the main one (proxy, log shipper, agent).
- **Startup probe** - Gives a slow app time to boot before liveness/readiness checks begin.
- **StatefulSet** - Workload with stable names, ordered lifecycle, and per-replica storage. For stateful apps.
- **StorageClass** - The "builder" that provisions PVs dynamically.

## T

- **Taint / Toleration** - A node sign ("no visitors") and the Pod badge that allows ignoring it.
- **Topology spread constraint** - Distributes Pods evenly across nodes/zones.

## V

- **Volume** - A storage shelf mounted into a container (emptyDir, configMap, PVC, etc.).
- **VPA (VerticalPodAutoscaler)** - Adjusts Pod CPU/memory requests instead of replica count.

## W

- **Workload** - A generic name for objects that run Pods: Deployment, StatefulSet, DaemonSet, Job, CronJob.

## The three questions that explain most of Kubernetes

1. **What does this object want?** (its `spec`)
2. **Who is responsible for making it real?** (a controller, kubelet, scheduler, or CNI)
3. **What is the actual state, and where can I see the difference?** (`status`, Events, logs)
