# 01 - The Kingdom: cluster, nodes, and the royal court

> Time: ~45 minutes | You learn: cluster, nodes, control plane, etcd, scheduler, kubelet, contexts

## The story

Your cluster is a **kingdom**. It has two kinds of places:

- **Castles** (nodes): the machines that actually run your little houses.
- **The royal court** (control plane): the part that decides what *should* be running and writes every decision into a giant memory book.

The royal court has four important people:

| Person | Real name | Job |
|--------|-----------|-----|
| The front gate | `kube-apiserver` | Every request goes through here. Nobody talks to the memory book directly. |
| The memory book | `etcd` | Stores the truth: "there should be 3 web Pods". Lose this and you lose the kingdom. |
| The matchmaker | `kube-scheduler` | Picks which castle a new Pod should live in. |
| The caretaker | `kube-controller-manager` | Runs little control loops: "we want 3, I see 2, make another one". |

Every castle also has a **castle manager** called `kubelet`. The kubelet talks to the royal court, starts containers, and reports back. Containers are actually started by the container runtime (usually `containerd`), which the kubelet bosses around.

There is also a mail sorter called `kube-proxy` on each node. It makes Services work (chapter 06 will explain).

## The one big idea: desired state

You never tell Kubernetes "start this container now". You write down a wish:

> "I want 3 web Pods, each running nginx."

The royal court stores the wish in etcd. The caretaker compares the wish to reality, forever, in a loop:

```
while true:
    if actual != desired:
        fix it
```

That is the whole personality of Kubernetes. Everything else is details.

## Grown-up words

- **Cluster**: the whole thing (control plane + nodes).
- **Node**: a machine in the cluster.
- **Control plane**: the API server, etcd, scheduler, and controller manager.
- **kubelet**: the agent on each node that starts and watches Pods.
- **Desired state / reconciliation**: the "make reality match the wish" loop.
- **Context**: which cluster + user + namespace your `kubectl` is currently talking to.

## Your mission

Look at your kingdom from above.

```bash
kubectl config current-context
kubectl get nodes -o wide
kubectl describe node k8s-dojo-worker | head -40
```

Now meet the royal court. In kind, the control plane parts run as Pods in `kube-system`:

```bash
kubectl get pods -n kube-system -o wide
kubectl get namespaces
```

Find `kube-apiserver`, `etcd`, `kube-scheduler`, and `kube-controller-manager` in that list. Notice they run on the control-plane node. Kind runs them as special "static pods" managed directly by the kubelet on that node, not by a Deployment.

Check the health of the court:

```bash
kubectl cluster-info
kubectl get --raw /readyz        # -> ok
kubectl get --raw /livez         # -> ok
```

See what the scheduler and nodes are thinking:

```bash
kubectl get events -A --sort-by=.lastTimestamp | tail -20
kubectl top nodes                # only after chapter 12 (metrics-server)
```

## The memory book rule

Everything you create goes through the API server and is saved in etcd. `kubectl get` reads from the API server, which reads from etcd (with caching). This is why:

- Deleting a Pod does not "uninstall" its image.
- If etcd is lost and has no backup, the cluster's memory is lost.
- Two people running `kubectl apply` at the same time can overwrite each other.

## Challenge

Meet the self-healing loop early. Find a CoreDNS Pod and delete it:

```bash
kubectl get pods -n kube-system -l k8s-app=kube-dns
kubectl delete pod <one-coredns-pod-name> -n kube-system
kubectl get pods -n kube-system -l k8s-app=kube-dns --watch
```

Within seconds a new Pod appears. Nobody told it to. The caretaker noticed reality no longer matched the wish.

Press `Ctrl+C` to stop watching.

## Check yourself

1. Which component stores the cluster's state?
2. What does the scheduler do, and what does the kubelet do?
3. Why did the deleted CoreDNS Pod come back?

<details>
<summary>Show answers</summary>

1. `etcd`, the memory book. The API server is the only component that talks to it directly.
2. The scheduler chooses a node for a new Pod. The kubelet on that node starts the containers and reports their status.
3. CoreDNS is managed by a Deployment (via a ReplicaSet). The controller manager saw that the desired number of replicas was no longer met, so it created a replacement. That is reconciliation.

</details>

---

Next: [02 - Pods: Little Houses](02-pods.md)
