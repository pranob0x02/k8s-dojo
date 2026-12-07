# 02 - Pods: little houses

> Time: ~60 minutes | You learn: Pod, container, image, manifest anatomy, init containers, shared volumes, kubectl basics

## The story

A **Pod** is a little house. Inside the house live one or more **containers** - workers doing a job. They share the same address (IP) and can share the same shelves (volumes). A house is the smallest thing Kubernetes knows how to place on a castle (node).

A **container image** is the blueprint from the toy factory: `nginx:1.27-alpine` means "the nginx worker, version 1.27, small alpine flavour". When the house is built, the blueprint is turned into a real running worker.

Here is a whole Pod, written as a wish (a **manifest**):

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: hello-pod
  labels:
    app: hello
spec:
  containers:
    - name: web
      image: nginx:1.27-alpine
      ports:
        - containerPort: 80
```

Four things every manifest has:

| Field | Meaning |
|-------|---------|
| `apiVersion` | Which rulebook this object follows |
| `kind` | What kind of object it is (`Pod`, `Service`, ...) |
| `metadata` | Name, labels, namespace - the name tags |
| `spec` | The wish: what you want |

## Your mission 1: build a house

```bash
cat labs/02-pods/pod.yaml
kubectl apply -f labs/02-pods/pod.yaml
kubectl get pods -o wide
kubectl describe pod hello-pod
```

Read the Events at the bottom of `describe`. You should see the image being pulled and the container starting.

Now poke around inside:

```bash
kubectl logs hello-pod
kubectl exec -it hello-pod -- sh
# inside the container:
hostname
ls /usr/share/nginx/html
exit
```

Visit the worker from your computer:

```bash
kubectl port-forward pod/hello-pod 8080:80
# open http://localhost:8080 in another terminal
```

Press `Ctrl+C` to stop the tunnel.

## A Pod is mortal

Bare Pods are **not** replaced when they die. Try it:

```bash
kubectl delete pod hello-pod
kubectl get pods
```

Gone. Forever. This is why real workloads use Deployments (chapter 04) instead of bare Pods.

## Your mission 2: a house with helpers

Real Pods often have more than one container, and containers that run **before** the main one. An **init container** is a helper that must finish successfully before the workers start.

```bash
cat labs/02-pods/pod-with-init.yaml
kubectl apply -f labs/02-pods/pod-with-init.yaml
kubectl get pod builder-pod
kubectl logs builder-pod -c make-page        # the init container
kubectl logs builder-pod -c web              # the main container
kubectl port-forward pod/builder-pod 8080:80
```

Open http://localhost:8080. The page was written by the init container into a shared `emptyDir` volume, and the nginx worker serves it. Two containers, one house, one shelf.

Containers in a Pod share:

- **Network**: same IP, so they talk over `localhost`.
- **Volumes**: shelves you mount into each container.
- **Lifecycle**: they start and stop together.

Common helper patterns: a sidecar (extra worker beside the main one), an init container (setup before start), an ambassador (proxy to the outside world).

## The command loop you will use forever

```bash
kubectl get pods                 # what exists?
kubectl describe pod <name>      # why is it like that? (read Events)
kubectl logs <name>              # what did it say?
kubectl exec -it <name> -- sh    # let me look inside
kubectl delete pod <name>        # remove it
```

When something is weird, run them in that order. You will solve 90% of problems this way.

## Challenge

Edit `labs/02-pods/pod-with-init.yaml` and change the HTML message written by the init container. Apply it again and explain why the page did **not** change:

```bash
kubectl apply -f labs/02-pods/pod-with-init.yaml
kubectl port-forward pod/builder-pod 8080:80
```

Hint: most fields of a running Pod are immutable. Kubernetes does not recreate a Pod just because you changed its manifest.

Fix it by deleting the Pod and applying again:

```bash
kubectl delete pod builder-pod
kubectl apply -f labs/02-pods/pod-with-init.yaml
```

## Check yourself

1. What is the difference between a Pod and a container?
2. What does an init container do, and when does it run?
3. Why did the modified manifest not change the running Pod?

<details>
<summary>Show answers</summary>

1. A container is one worker process. A Pod is the house around one or more containers, with a shared network, volumes, and lifecycle.
2. It runs setup tasks before the main containers start. It must exit successfully; if it fails, the Pod restarts it and the main containers never start.
3. Pods are largely immutable. Applying a changed manifest to an existing Pod updates only a few fields. The init container already ran, so its output stays. To re-run it you must delete and recreate the Pod.

</details>

---

Next: [03 - Name Tags & Villages](03-labels-namespaces.md)
