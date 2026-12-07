# 08 - Notes & Treasure Chests: ConfigMaps and Secrets

> Time: ~50 minutes | You learn: ConfigMap, Secret, env vars vs mounted files, hot reload, base64 reality

## The story

Workers need instructions (configuration) and sometimes secrets (passwords, tokens). Keep them out of the container image so you can change them without rebuilding.

- A **ConfigMap** is a note on the wall: plain configuration (`APP_COLOR=blue`, `greeting.txt`).
- A **Secret** is a treasure chest: passwords, tokens, certificates.

Both can reach a container in two ways:

1. **Environment variables** - copied in when the container starts. Simple, but frozen at start time.
2. **Files in a volume** - mounted from a shelf. Can update while the Pod runs (after a short delay).

## Important truth about Secrets

Kubernetes Secrets are **base64-encoded, not encrypted**. Base64 is a spelling trick, not a lock. Anyone who can read the Secret object can decode it in one command.

Real protection comes from:

- RBAC (who may read Secrets) - chapter 13.
- Encryption at rest in etcd (cluster setup).
- External secret stores like HashiCorp Vault + External Secrets Operator - exactly what your `cdc_observability_platform` repo does.

## Your mission 1: notes as environment variables

```bash
cat labs/08-config/config.yaml
kubectl apply -f labs/08-config/config.yaml
cat labs/08-config/pods.yaml
kubectl apply -f labs/08-config/pods.yaml
kubectl get configmaps
kubectl get pods
kubectl exec env-demo -- printenv APP_COLOR
```

The Pod uses `configMapKeyRef` to pull one key from the ConfigMap into an environment variable.

Change the note:

```bash
kubectl patch configmap app-config -p '{"data":{"APP_COLOR":"red"}}'
kubectl exec env-demo -- printenv APP_COLOR
```

Still `blue`. The environment was built at container start. Restart the Pod to see the new value:

```bash
kubectl delete pod env-demo
kubectl apply -f labs/08-config/pods.yaml
kubectl exec env-demo -- printenv APP_COLOR   # now red
```

This surprises people in production. Deployments help: a rollout creates new Pods, so env changes take effect on deploy.

## Your mission 2: notes as files (hot reload)

```bash
kubectl exec file-demo -- cat /etc/config/greeting.txt
kubectl patch configmap app-config --type merge \
  -p '{"data":{"greeting.txt":"Hello from a changed ConfigMap!"}}'
```

Wait up to 60 seconds (the kubelet syncs mounted ConfigMaps periodically), then:

```bash
kubectl exec file-demo -- cat /etc/config/greeting.txt
```

The file changed while the Pod kept running. The app still needs to notice the change (many apps watch the file; nginx needs a reload).

Keys mounted as files:

```bash
kubectl exec file-demo -- ls -l /etc/config
```

## Your mission 3: the treasure chest

```bash
kubectl get secret db-secret
kubectl describe secret db-secret
kubectl get secret db-secret -o yaml
```

The `describe` hides values; the YAML shows base64. Decode it:

```bash
kubectl get secret db-secret -o jsonpath='{.data.password}' | base64 -d ; echo
```

Read it as an environment variable inside a Pod:

```bash
kubectl exec secret-demo -- printenv DB_PASSWORD
```

You can create Secrets from the command line too:

```bash
kubectl create secret generic api-key \
  --from-literal=token=super-secret-token \
  --dry-run=client -o yaml
```

`stringData` vs `data`: `stringData` lets you write plain text in YAML; the API server converts it to base64 for you. `data` expects base64. Both end up encoded (not encrypted) in etcd.

## Challenge

1. Add a new key `MODE=party` to `app-config` and inject it into `env-demo` as an environment variable (edit the Pod manifest, delete the Pod, and re-apply it).
2. Make `db-secret` immutable (`immutable: true`) and observe what happens when you try to change it.
3. Explain why storing a Secret in Git as YAML is still a bad idea even though it is "encoded".

Clean up:

```bash
kubectl delete -f labs/08-config/
```

## Check yourself

1. Why do env vars from a ConfigMap not update when the ConfigMap changes?
2. Why are mounted ConfigMap files eventually updated, and what can go wrong?
3. Is a Kubernetes Secret encrypted? How should you actually protect secrets?

<details>
<summary>Show answers</summary>

1. Environment variables are a snapshot taken when the container process starts. Changing the source does not change the running process.
2. The kubelet periodically re-syncs projected volumes (roughly a minute). The change can be delayed, and the application must reload the file itself.
3. No - it is base64-encoded. Protect secrets with RBAC, encryption at rest, and external secret managers (Vault + ESO), and never commit plaintext secrets to Git.

</details>

---

Next: [09 - Memory Rooms & Numbered Houses](09-storage-statefulsets.md)
