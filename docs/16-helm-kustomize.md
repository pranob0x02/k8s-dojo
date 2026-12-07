# 16 - Recipe Boxes & Sticker Sheets: Helm and Kustomize

> Time: ~75 minutes | You learn: Helm charts, values, templating, releases, rollback; Kustomize bases and overlays

## The story

Writing the same 8 YAML files for dev, staging, and prod is boring and error-prone. The kingdom has two ways to reuse manifests:

- **Helm** is a **recipe box**. A chart is a recipe with blanks: `replicas: {{ .Values.replicaCount }}`. You fill in the blanks with a `values.yaml` file and get a full meal (rendered manifests). Helm also remembers each cooked meal as a **release**, so you can upgrade and roll back.
- **Kustomize** is a **sticker sheet**. You keep a plain, complete set of YAML (the **base**) and paste small stickers on top for each environment (the **overlays**): "2 replicas here", "this image there". No templating language at all.

Neither one is "Kubernetes". They are packaging tools. Underneath, they produce the same Pods, Services, and Deployments you have been writing by hand.

Your `cdc_observability_platform` and `k8s-otel-observability-lab` repos use Terraform's `helm_release` resource, which does the same install/upgrade/rollback that you are about to do with the `helm` CLI.

## Your mission 1: render a chart without installing it

```bash
tree labs/16-packaging/hello-chart 2>/dev/null || find labs/16-packaging/hello-chart -type f
cat labs/16-packaging/hello-chart/Chart.yaml
cat labs/16-packaging/hello-chart/values.yaml
cat labs/16-packaging/hello-chart/templates/deployment.yaml
```

Look for the blanks: `{{ .Release.Name }}`, `{{ .Values.replicaCount }}`, `{{ .Values.image.repository }}`.

Render it (this is the magic trick - no cluster changes):

```bash
helm template hello labs/16-packaging/hello-chart
```

Notice how the placeholder values became real YAML. This output is exactly what Helm sends to the API server.

## Your mission 2: install, upgrade, roll back

```bash
helm install hello labs/16-packaging/hello-chart
helm list
kubectl get deployment,service -l app=hello
helm get manifest hello
```

Upgrade to 4 replicas:

```bash
helm upgrade hello labs/16-packaging/hello-chart --set replicaCount=4
kubectl get pods -l app=hello
helm history hello
```

Upgrade to a broken image:

```bash
helm upgrade hello labs/16-packaging/hello-chart \
  --set image.tag=this-tag-does-not-exist
kubectl get pods -l app=hello
helm status hello
```

Roll back to revision 1:

```bash
helm rollback hello 1
kubectl get pods -l app=hello
helm history hello
```

Helm's release history is a log of what you asked for. It is not magic: rolling back means applying an older rendered manifest.

Uninstall:

```bash
helm uninstall hello
kubectl get deployment,service
```

## Your mission 3: Kustomize in one minute

```bash
find labs/16-packaging/kustomize -type f
cat labs/16-packaging/kustomize/base/kustomization.yaml
cat labs/16-packaging/kustomize/overlays/dev/kustomization.yaml
cat labs/16-packaging/kustomize/overlays/prod/kustomization.yaml
```

Render each environment without applying:

```bash
kubectl kustomize labs/16-packaging/kustomize/overlays/dev
kubectl kustomize labs/16-packaging/kustomize/overlays/prod
```

Diff the outputs: the dev overlay says 2 replicas, the prod overlay says 4 plus an nginx image tag patch. Same base, different stickers.

Apply one:

```bash
kubectl apply -k labs/16-packaging/kustomize/overlays/dev
kubectl get deployment,service
```

`kubectl apply -k` runs Kustomize for you. No extra tool needed.

## Helm vs Kustomize

| | Helm | Kustomize |
|---|------|-----------|
| Style | templating (`{{ }}`) | overlays/patches on plain YAML |
| Best for | distributing apps, versioned charts | managing your own app across environments |
| History/rollback | built-in releases and revisions | none (use Git + GitOps) |
| Learning curve | higher (templates, values, scopes) | low (it is just YAML) |
| Built into kubectl | no | yes (`-k`) |

Many teams use both: Kustomize to manage values/config for a chart, Helm to install third-party software.

## Challenge

1. Use `--set` to change the service port and confirm the rendered Service changes.
2. Change the `labels` sticker value in the prod overlay and verify it appears on both Deployment and Service. (Check the current Kustomize docs for the exact field name and options.)
3. Run `helm template` on a real third-party chart (for example `helm repo add prometheus-community https://prometheus-community.github.io/helm-charts` then `helm template ...`) and find the Deployment, Service, and RBAC objects inside. This is what your Terraform applied.

Clean up:

```bash
helm uninstall hello 2>/dev/null || true
kubectl delete -k labs/16-packaging/kustomize/overlays/dev
```

## Check yourself

1. What does a Helm chart actually produce?
2. What is the difference between `helm install`, `helm upgrade`, and `helm rollback`?
3. When would you reach for Kustomize instead of Helm?

<details>
<summary>Show answers</summary>

1. Rendered Kubernetes manifests (YAML) - the same kinds of objects you write by hand, with values substituted in.
2. Install creates a release from a chart. Upgrade renders a new revision of that release and applies it. Rollback re-applies an earlier revision.
3. When you own the application manifests and need small per-environment changes without a templating language - especially with GitOps, where plain YAML diffs are easier to review.

</details>

---

Next: [17 - Capstone: Space Zoo](17-capstone.md)
