# 13 - Keys, Badges & Doors: RBAC and Pod security

> Time: ~65 minutes | You learn: authentication vs authorization, ServiceAccount, Role, ClusterRole, binding, tokens, securityContext, Pod Security Admission

## The story

The kingdom has many doors. Two questions must be answered at every door:

1. **Who are you?** (authentication) - your face, your token, your certificate.
2. **What may you do?** (authorization) - your badge and the list of doors it opens.

Kubernetes uses **RBAC** (Role-Based Access Control) for question 2:

| Object | Castle story |
|--------|--------------|
| **ServiceAccount** | A badge for a robot/Pod (not a human) |
| **Role** | A list of allowed actions inside one village (namespace) |
| **ClusterRole** | A list of allowed actions across the whole kingdom |
| **RoleBinding** | "Give this badge this list, in this village" |
| **ClusterRoleBinding** | "Give this badge this list, everywhere" |

Humans usually authenticate with certificates or OIDC. Pods authenticate with ServiceAccount tokens.

## Your mission 1: create a limited badge

```bash
cat labs/13-rbac/rbac.yaml
kubectl apply -f labs/13-rbac/rbac.yaml
kubectl get serviceaccounts,roles,rolebindings -n rbac-lab
```

The Role allows `get`, `list`, and `watch` on Pods and Pod logs - and nothing else.

Test it with impersonation (you stay yourself; you just ask "what if I were this badge?"):

```bash
kubectl auth can-i list pods -n rbac-lab --as=system:serviceaccount:rbac-lab:pod-reader
kubectl auth can-i delete pods -n rbac-lab --as=system:serviceaccount:rbac-lab:pod-reader
kubectl auth can-i get secrets -n rbac-lab --as=system:serviceaccount:rbac-lab:pod-reader
kubectl auth can-i list pods -n default --as=system:serviceaccount:rbac-lab:pod-reader
```

You should see `yes`, `no`, `no`, `no`. A badge that works in one village does not work in another.

See everything a badge can do:

```bash
kubectl auth can-i --list -n rbac-lab --as=system:serviceaccount:rbac-lab:pod-reader
```

## Your mission 2: tokens and the default badge

Pods get a ServiceAccount token mounted automatically (unless disabled):

```bash
kubectl -n rbac-lab run token-demo --image=busybox:1.36 \
  --overrides='{"spec":{"serviceAccountName":"pod-reader"}}' -- sleep 3600
kubectl -n rbac-lab exec token-demo -- ls /var/run/secrets/kubernetes.io/serviceaccount
```

You will see `token`, `ca.crt`, and `namespace`. That token is how a Pod proves who it is to the API server.

Mint a token on demand (useful for debugging):

```bash
kubectl -n rbac-lab create token pod-reader
```

Do not paste real tokens into chats, logs, or Git. They are passwords.

You can turn automounting off on a ServiceAccount or a Pod:

```yaml
automountServiceAccountToken: false
```

Every namespace also has a `default` ServiceAccount. If you do not specify one, your Pods use it. It usually has very few permissions, but it is still an identity - do not ignore it.

## Your mission 3: lock the Pods themselves

RBAC controls API access. **Pod Security Admission (PSA)** controls what a Pod is allowed to look like. Namespaces can carry labels like:

```bash
kubectl label namespace rbac-lab \
  pod-security.kubernetes.io/enforce=restricted \
  pod-security.kubernetes.io/warn=restricted
```

Now try a normal, root-running Pod:

```bash
kubectl -n rbac-lab run bad-pod --image=nginx:1.27-alpine
```

You should get an error explaining that the Pod violates the `restricted` policy (root user, no seccomp, capabilities not dropped).

A compliant Pod looks like this:

```bash
cat labs/13-rbac/secure-pod.yaml
kubectl apply -f labs/13-rbac/secure-pod.yaml
kubectl -n rbac-lab get pod secure-demo
```

Key `securityContext` ideas:

```yaml
securityContext:
  runAsNonRoot: true
  runAsUser: 1000
  seccompProfile:
    type: RuntimeDefault
containers:
  - name: app
    securityContext:
      allowPrivilegeEscalation: false
      readOnlyRootFilesystem: true
      capabilities:
        drop: ["ALL"]
```

This is defense in depth: even if the app is compromised, it is not root, cannot escalate, and has almost no capabilities.

## The least-privilege habit

Your `k8s-otel-observability-lab` gives each microservice its own ServiceAccount and Vault policy (`modules/security-vault/service-identity.tf`). That is exactly this idea: one badge per robot, only the doors it needs. Compare that with giving everything `cluster-admin` - powerful, convenient, and one breach away from a very bad day.

## Challenge

1. Create a ClusterRole that allows `get` and `list` on `nodes`, bind it to the `pod-reader` ServiceAccount with a ClusterRoleBinding, and verify with `kubectl auth can-i get nodes --as=...`.
2. Confirm that the same badge still cannot delete nodes.
3. Try running a Pod as `runAsUser: 0` in `rbac-lab` after the restricted label. Read the rejection message carefully.

Clean up:

```bash
kubectl delete namespace rbac-lab
```

## Check yourself

1. What is the difference between authentication and authorization?
2. When do you use a Role vs a ClusterRole?
3. What does Pod Security Admission protect that RBAC does not?

<details>
<summary>Show answers</summary>

1. Authentication proves identity ("who are you?"). Authorization decides permissions ("what may you do?"). RBAC handles authorization.
2. Use a Role for namespace-scoped permissions and a ClusterRole for cluster-scoped resources (nodes, namespaces, CRDs) or permissions that must apply across all namespaces via bindings.
3. RBAC controls who can call the API. PSA controls the shape and privileges of the Pods themselves (root, capabilities, host access, seccomp), preventing dangerous workloads even when the creator is allowed to create Pods.

</details>

---

Next: [14 - Walls](14-network-policies.md)
