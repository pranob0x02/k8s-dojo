# 00 - Setup: building your kingdom

> Time: ~45 minutes | You need: Docker, kind, kubectl, helm, curl

## The story

Before you can rule a kingdom, you need a kingdom. In this course the kingdom is a **Kubernetes cluster** running inside Docker on your computer. It is small, it is fake, and it is completely disposable. You can blow it up and rebuild it as many times as you like.

We will use a tool called **kind** ("Kubernetes IN Docker"). It builds a real multi-node Kubernetes cluster out of Docker containers. On your laptop. For free. In about 60 seconds.

## What you need

- A Linux machine, or Windows with WSL2, or macOS.
- Docker running (`docker info` must work).
- At least 8 GB of RAM free. We use 3 small nodes; 6 GB can work but be patient.
- An internet connection for pulling images.

If you are on Windows, run everything inside your WSL2 Ubuntu terminal with Docker Desktop integration enabled.

## Check your toolbox

From this repo:

```bash
make doctor
```

You want to see five `[ok]` lines:

```
  [ok]      docker
  [ok]      kind
  [ok]      kubectl
  [ok]      helm
  [ok]      curl
  [ok]      Docker daemon is running
```

If a tool is missing, install it from the official docs:

| Tool | Official install guide |
|------|------------------------|
| Docker | https://docs.docker.com/engine/install/ |
| kind | https://kind.sigs.k8s.io/docs/user/quick-start/#installation |
| kubectl | https://kubernetes.io/docs/tasks/tools/ |
| helm | https://helm.sh/docs/intro/install/ |

On Ubuntu/WSL, `kubectl` can be installed with the official binary:

```bash
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
```

`kind` with a pinned, known-good version:

```bash
curl -Lo kind https://kind.sigs.k8s.io/dl/v0.24.0/kind-linux-amd64
chmod +x kind
sudo mv kind /usr/local/bin/kind
```

Check https://kind.sigs.k8s.io for a newer version if yours is old.

## Build the kingdom

```bash
make up
```

This creates a cluster named `k8s-dojo` with one control plane and two worker nodes, plus port mappings we will use later (80, 443, 30080).

Expected output ends with something like:

```
NAME                     STATUS   ROLES           AGE   VERSION
k8s-dojo-control-plane   Ready    control-plane   20s   v1.31.x
k8s-dojo-worker          Ready    <none>          5s    v1.31.x
k8s-dojo-worker2         Ready    <none>          5s    v1.31.x
```

## Your first kubectl spells

`kubectl` is your messenger bird. It flies to the royal court (the API server) and asks questions or gives orders.

```bash
# Which cluster am I talking to?
kubectl config current-context
# -> kind-k8s-dojo

# What is here?
kubectl get nodes
kubectl get namespaces
kubectl get pods -A

# What is the royal court doing?
kubectl cluster-info
kubectl get --raw /readyz
```

`kubectl get pods -A` means "get pods in **A**ll namespaces". You will type it a thousand times.

## The most important command in this course

```bash
kubectl describe <kind> <name>
```

Apply it to a node right now:

```bash
kubectl describe node k8s-dojo-control-plane | head -50
```

Read the output. Names, labels, taints, capacity, and events are all in there. When anything breaks, this is where the story is told.

## Ports, just in case

The cluster config maps host ports:

| Host port | Used for | Chapter |
|-----------|----------|---------|
| 80 / 443 | Ingress (the castle gate) | 07 |
| 30080 | NodePort service demo | 06 |

If one of those is already busy on your machine, edit `scripts/kind-config.yaml` (change `hostPort`), run `make reset`, and adjust the URLs the lessons show. If port 80 is busy, use `80 -> 8080` style mapping and open `http://localhost:8080` instead.

## Destroy and rebuild

The kingdom is disposable:

```bash
make down     # delete everything
make up       # build a fresh kingdom
make reset    # both, in one go
```

`make status` shows nodes and all pods when you are lost.

## Your mission

1. Run `make up`.
2. Run every command in "Your first kubectl spells".
3. Run `kubectl describe node k8s-dojo-worker`.
4. Run `make down` and then `make up` again. Feel how cheap it is.

## Challenge

Find out which Kubernetes version your cluster is running, and which container image the `kube-proxy` Pod is using:

```bash
kubectl version
kubectl get pods -n kube-system
```

Hint: `kubectl get pod <name> -n kube-system -o yaml | grep image:`

## Check yourself

1. What is the difference between a cluster, a node, and a Pod?
2. What command shows *why* something is broken?
3. What does `make reset` do, and why is that useful?

<details>
<summary>Show answers</summary>

1. A cluster is the whole kingdom; a node is one machine (castle) inside it; a Pod is the smallest unit of work (a little house) that runs on a node.
2. `kubectl describe` - it shows status, conditions, and Events at the bottom.
3. It deletes and recreates the whole cluster. Useful when you have made a mess and want a clean, known-good kingdom without re-reading old mistakes.

</details>

---

Next: [01 - The Kingdom](01-the-kingdom.md)
