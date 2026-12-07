# 06 - The Front Desk: Services and pod networking

> Time: ~60 minutes | You learn: ClusterIP, NodePort, DNS, Endpoints, selectors, load balancing

## The story

Pods are mortal. They die, get new names, and get new IP addresses. If your frontend remembered "talk to 10.244.1.7", it would break every time that Pod was replaced.

So the kingdom has a **front desk**: a **Service**. You talk to the front desk at a stable address, and it forwards your request to whichever healthy Pods match its label selector - even as Pods come and go.

```
                  +--> Pod api-aaa (10.244.1.7)
you -> Service ---|
     (stable IP)  +--> Pod api-bbb (10.244.2.9)
```

Services find Pods using the same name tags from chapter 03:

```yaml
selector:
  app: api
```

If the selector matches nothing, the Service has no **Endpoints**, and nobody can reach anything. This is the single most common Service bug.

## The four Service types

| Type | Who can reach it? | Castle story |
|------|-------------------|--------------|
| `ClusterIP` (default) | Only from inside the cluster | Front desk visible inside the kingdom |
| `NodePort` | From outside, via `<node-ip>:<30000-32767>` | A public door on every castle |
| `LoadBalancer` | From outside, via a cloud load balancer | A royal road to the kingdom (needs a cloud or MetalLB) |
| `ExternalName` | A DNS alias to an outside host | A signpost pointing outside |

## Your mission 1: call the front desk from inside

```bash
cat labs/06-services/services.yaml
kubectl apply -f labs/06-services/services.yaml
kubectl get deployments,pods -l app=api
kubectl get services
kubectl get endpointslices -l kubernetes.io/service-name=api
```

We deployed two `api` Pods using the `traefik/whoami` image, which prints its own Pod name and IP. Now call the Service over DNS from a client Pod inside the cluster:

```bash
kubectl exec -it client -- sh
# inside the client:
nslookup api
wget -qO- http://api
wget -qO- http://api
exit
```

Run the two `wget` calls again a few times. Notice the `Hostname:` line changing. The Service is load-balancing across both Pods. The DNS name `api` expands to the full form:

```
api.default.svc.cluster.local
```

Try it: `wget -qO- http://api.default.svc.cluster.local`.

## Your mission 2: a public door (NodePort)

The same app is also exposed as a NodePort Service on port `30080`:

```bash
kubectl get service api-nodeport
kubectl get service api-nodeport -o yaml | grep -A3 ports
```

Because our kind config maps host port `30080` to the cluster, you can visit:

```
http://localhost:30080
```

Open it in a browser and refresh. Different Pods answer. In a real cluster you would use the node's IP instead.

## Your mission 3: break it (on purpose)

Delete the front desk's matching rule and watch traffic die:

```bash
kubectl patch service api -p '{"spec":{"selector":{"app":"apii"}}}'
kubectl get endpointslices -l kubernetes.io/service-name=api
kubectl exec -it client -- wget -qO- -T 3 http://api
```

The Endpoints list is empty and the request hangs or fails. The Pods are perfectly healthy - the front desk is just looking for a name tag that nobody has.

Look at the old-style view too:

```bash
kubectl get endpoints api
kubectl describe service api
```

Fix it:

```bash
kubectl patch service api -p '{"spec":{"selector":{"app":"api"}}}'
kubectl exec -it client -- wget -qO- -T 3 http://api
```

## How traffic actually flows

1. DNS resolves `api` to the Service's ClusterIP.
2. The node's `kube-proxy` has rules that intercept that ClusterIP.
3. Those rules choose one ready Pod IP (iptables/IPVS) and send the packet there.
4. Only Pods whose **readiness probe** passes (chapter 10) are in the Endpoints list.

This is also why a Service is not a real process and has no log of its own. It is a set of rules plus a name.

## Challenge

1. Scale `api` to 4 replicas and confirm the front desk balances across more Pods.
2. Add a third Service type `ExternalName` pointing at `example.com`, then look it up from inside the client Pod with `nslookup`.
3. Change `api` back to a `ClusterIP` service and explain why `kubectl port-forward` still works even though the Service is "internal".

Hint for 3: `port-forward` connects directly to a Pod, bypassing Services entirely.

Clean up when done:

```bash
kubectl delete -f labs/06-services/services.yaml
```

## Check yourself

1. Why does a Service survive when all its Pods are replaced?
2. What are Endpoints, and what makes a Pod appear in them?
3. Your Service returns nothing. What are the first two things you check?

<details>
<summary>Show answers</summary>

1. The Service has its own stable identity (ClusterIP + DNS name) and continuously selects Pods by label, so replacements are picked up automatically.
2. Endpoints (or EndpointSlices) are the list of Pod IPs a Service forwards to. A Pod appears when its labels match the Service selector and it is Ready (readiness probe passing).
3. Check the Service selector against the Pod labels, and check the Endpoints list. If Endpoints are empty, it is almost always a selector mismatch or unready Pods.

</details>

---

Next: [07 - The Castle Gate](07-ingress.md)
