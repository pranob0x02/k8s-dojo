# 14 - Walls: NetworkPolicies (optional boss level)

> Time: ~50 minutes | You learn: default-allow, default-deny, ingress/egress rules, selectors, why the CNI matters

## The story

Inside the kingdom, every house can currently walk into every other house. That is convenient and terrifying. In a real kingdom you build **walls and doors**: a database should only accept visitors from the API, not from the whole world.

A **NetworkPolicy** is a wall with rules:

- It selects Pods with a label selector.
- It lists what traffic is allowed **in** (ingress) and **out** (egress).
- Policies are **additive**: once one policy selects a Pod, only explicitly allowed traffic gets through. Adding another policy can only add permissions, never remove them.

```
default deny everything
        +
allow Pods with app=web to reach app=api on port 80
        =
one narrow door in a solid wall
```

## The catch: your network plugin must care

NetworkPolicy is enforced by the **CNI plugin** (the thing that builds Pod networking). The default CNI in kind (`kindnet`) **ignores** NetworkPolicies. Your YAML will apply successfully and do absolutely nothing.

This is a wonderful lesson: Kubernetes objects are wishes; something must enforce them.

To do this chapter properly, build a second cluster with Calico:

```bash
kind create cluster --name k8s-dojo-netpol --config scripts/kind-calico-config.yaml
kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v3.29.1/manifests/calico.yaml
kubectl -n kube-system rollout status daemonset/calico-node --timeout=180s
kubectl config use-context kind-k8s-dojo-netpol
kubectl get nodes
```

(If that Calico version has moved on, use the current install manifest from https://docs.tigera.io/calico/latest/getting-started/kubernetes/kind.)

Your original `k8s-dojo` cluster stays untouched. Use `kubectl config get-contexts` to see both, and `kubectl config use-context kind-k8s-dojo` to go back.

> Short on RAM? You can still read this chapter and apply the manifests on the normal cluster - the policies will just be ignored. Run the tests and notice that "nothing happens". That is the lesson too.

## Your mission 1: prove everything can talk

```bash
cat labs/14-network-policy/apps.yaml
kubectl apply -f labs/14-network-policy/apps.yaml
kubectl get pods
```

Three Pods: `web` (good visitor), `intruder` (bad visitor), and `api` (nginx) behind a Service. Both visitors should reach the API:

```bash
kubectl exec web -- wget -qO- -T 3 http://api
kubectl exec intruder -- wget -qO- -T 3 http://api
```

Both work. No walls yet.

## Your mission 2: build a wall with one door

```bash
cat labs/14-network-policy/policies.yaml
kubectl apply -f labs/14-network-policy/policies.yaml
kubectl get networkpolicies
```

There are two policies:

1. `default-deny-ingress` selects every Pod and denies all ingress.
2. `api-allow-web` selects `app=api` and allows ingress only from Pods with `app=web` on port 80.

Test again:

```bash
kubectl exec web -- wget -qO- -T 3 http://api
kubectl exec intruder -- wget -qO- -T 3 http://api
```

On Calico: `web` still works, `intruder` times out. On default kindnet: both still work, because nothing enforces the policy.

Check whether your cluster is enforcing:

```bash
kubectl -n kube-system get pods | grep -E 'calico|cilium|kindnet'
```

## How to read a NetworkPolicy

```yaml
spec:
  podSelector:            # who is protected by this policy?
    matchLabels:
      app: api
  policyTypes: [Ingress]  # which direction does it control?
  ingress:
    - from:
        - podSelector:    # who may come in? (same namespace by default)
            matchLabels:
              app: web
      ports:
        - protocol: TCP
          port: 80
```

Choose visitors with:

- `podSelector` - Pods in the same namespace.
- `namespaceSelector` - whole namespaces (label the namespace first).
- `ipBlock` - raw CIDR ranges (outside traffic).

Rules to remember:

- Pods with no policy selecting them remain open.
- A default-deny policy is the usual starting point.
- Egress policies are separate. Denying egress can break DNS - remember to allow UDP/TCP 53 to kube-system.
- NetworkPolicies do not encrypt traffic. They are walls, not secret tunnels.

## Challenge

1. Add an `egress` default-deny to the `web` Pod and watch its request to `api` fail - then allow egress only to `app=api:80` and to DNS (`kube-system`, port 53).
2. Label the namespace `purpose=zoo` and write a rule that allows ingress from **any Pod in namespaces labelled** `purpose=zoo`.
3. Explain why applying a second policy can never "undo" the first one in this chapter. (Hint: additive.)

Clean up:

```bash
kubectl delete -f labs/14-network-policy/
kind delete cluster --name k8s-dojo-netpol
kubectl config use-context kind-k8s-dojo
```

## Check yourself

1. What is a NetworkPolicy, and what enforces it?
2. What does "policies are additive" mean?
3. Why might a policy appear to do nothing on kind?

<details>
<summary>Show answers</summary>

1. A Kubernetes object that selects Pods and declares allowed ingress/egress traffic. It is enforced by the CNI plugin, not by the API server.
2. Once a Pod is selected by any policy, only allowed traffic passes; extra policies can only add allowed paths, never deny paths that another policy allows. To deny, remove the allow (or use deny-by-default plus narrow allows).
3. kind's default CNI (kindnet) does not implement NetworkPolicy enforcement, so the policies are stored but ignored. A CNI such as Calico or Cilium is required.

</details>

---

Next: [15 - New Rules & Magic Robots](15-crds-operators.md)
