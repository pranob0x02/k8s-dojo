# 07 - The Castle Gate: Ingress

> Time: ~60 minutes | You learn: Ingress, ingress controller, path routing, 404 vs 503 debugging

## The story

Services are front desks, but each one is hidden inside the kingdom. Visitors from outside need one big **castle gate** with a map:

```
visitor -> gate:80 -> /apple  -> Service apple
                   -> /banana -> Service banana
```

That map is an **Ingress**. But a map on a wall does nothing by itself. You need a **gatekeeper** who reads it and opens the right doors - an **Ingress Controller**. We use `ingress-nginx` (an nginx that watches Ingress objects and rewrites its config automatically).

Important distinction:

- **Ingress** = the rules (a Kubernetes object).
- **Ingress controller** = the software that enforces the rules (a Deployment + Service in the cluster).
- **IngressClass** = which controller should handle a given Ingress (`ingressClassName: nginx`).

Your other repos expose UIs with NodePort + kind port mappings. Ingress is the more production-like option: one entry point, many apps.

## Your mission 1: install the gatekeeper

```bash
make ingress
```

This applies the official kind-flavoured ingress-nginx manifest, then pins the controller to the control-plane node and waits for it to be ready. The pin matters: kind maps host ports 80/443 only on the control-plane node, so if the scheduler puts the controller on a worker, `curl localhost` reaches nothing.

```bash
kubectl get pods -n ingress-nginx -o wide
kubectl get service -n ingress-nginx
```

The controller Pod should show `k8s-dojo-control-plane` in the NODE column. If it is on a worker, re-run `make ingress` (it is idempotent) or patch its `nodeSelector` to include `ingress-ready: "true"`.

Our kind cluster was built with host ports 80 and 443 mapped to the control-plane node, and the node is labelled `ingress-ready=true`. That is exactly what this controller expects.

## Your mission 2: open two shops behind one gate

```bash
cat labs/07-ingress/apps.yaml
kubectl apply -f labs/07-ingress/apps.yaml
kubectl get deployments,pods,services,ingress
```

You now have two apps, each with its own Deployment, Service, and one shared Ingress with two paths. Test them from your computer:

```bash
curl http://localhost/apple
curl http://localhost/banana
```

The `whoami` image prints the Pod that answered, including its `Hostname:`. You should see an `apple-...` or `banana-...` name depending on the path.

Look at the map:

```bash
kubectl describe ingress fruit-gate
```

Notice `ingressClassName: nginx`, the two paths, and the backends (Service name + port).

## Your mission 3: break the map

Rename the Service that the Ingress points at:

```bash
kubectl patch ingress fruit-gate --type=json \
  -p='[{"op":"replace","path":"/spec/rules/0/http/paths/0/backend/service/name","value":"apple-typo"}]'
curl http://localhost/apple
```

You should get **503 Service Temporarily Unavailable**. The gate is fine; the door it points at does not exist. Look at the controller's logs:

```bash
kubectl logs -n ingress-nginx -l app.kubernetes.io/component=controller --tail=20
```

Fix it:

```bash
kubectl apply -f labs/07-ingress/apps.yaml
curl http://localhost/apple
```

Run the useful debugging trio:

```bash
kubectl get ingress
kubectl describe ingress fruit-gate
kubectl get endpointslices -l kubernetes.io/service-name=apple
```

Remember the difference:

- **404** from the ingress controller = no matching path/host rule.
- **503** from the ingress controller = rule matched, but its backend Service has no ready Pods (or the name is wrong).
- **502** = backend answered badly (often the wrong `targetPort`).

## Challenge

1. Add a third app `pear` on path `/pear` (copy the banana block and change names/labels).
2. Scale `apple` to 2 replicas and refresh `http://localhost/apple`; see which Pod answers.
3. Delete the Ingress object only (`kubectl delete ingress fruit-gate`) and request `/apple` again. What status code do you get, and why?
4. Extra credit (TLS): read https://kubernetes.io/docs/concepts/services-networking/ingress/#tls and try a self-signed certificate.

Clean up:

```bash
kubectl delete -f labs/07-ingress/apps.yaml
```

Keep the controller installed; later chapters do not need it, but the capstone does.

## Check yourself

1. What is the difference between an Ingress and an Ingress controller?
2. You get a 503 from the gate. What do you check first?
3. Why can a single Ingress route to many Services?

<details>
<summary>Show answers</summary>

1. Ingress is the rule object. The controller is the running software that watches Ingress objects and configures a real proxy (nginx) to enforce them. Without a controller, Ingress does nothing.
2. The backend Service name/port, and whether that Service has ready Endpoints (`kubectl get endpointslices`). A 503 means the gate could not find a working door.
3. Because each rule/path maps to a different backend Service, and the controller multiplexes all of them on one entry point.

</details>

---

Next: [08 - Notes & Treasure Chests](08-configmaps-secrets.md)
