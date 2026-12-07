# 15 - New Rules & Magic Robots: CRDs and Operators

> Time: ~45 minutes | You learn: CustomResourceDefinition, custom resources, controllers, the reconcile loop, operators

## The story

Kubernetes ships with rules for Pods, Services, Deployments... but a kingdom can learn new rules. You can teach it a new object type:

- A **CustomResourceDefinition (CRD)** is the new rule: "from now on there is a thing called a `CronTab`, and it has these fields."
- A **CustomResource (CR)** is one instance of that rule: "here is my CronTab named `hello`."
- A **controller** is a robot that watches the new objects and does something about them.
- An **operator** is a controller with domain knowledge - a robot that knows how to run a database, a message queue, or an observability stack.

The royal court will happily store your new object even if no robot is watching. That is an important half-joke: **a CRD without a controller does nothing.**

## The reconcile loop

Every good robot repeats the same loop:

```
look at desired state (my custom resource)
look at actual state (what exists in the cluster)
if they differ:
    do the smallest action to move closer
repeat forever
```

This is the same desired-state idea from chapter 01, applied to new kinds of things. Examples in your own labs:

- **External Secrets Operator** watches `ExternalSecret` objects and creates normal Kubernetes `Secret`s from Vault.
- **Prometheus Operator** watches `ServiceMonitor` and `PrometheusRule` objects and updates Prometheus configuration.
- **CloudNativePG** watches a `Cluster` object and creates a real PostgreSQL cluster with backups.

## Your mission 1: teach the kingdom a new rule

```bash
cat labs/15-crds/crd.yaml
kubectl apply -f labs/15-crds/crd.yaml
kubectl wait --for=condition=Established crd/crontabs.stable.example.com --timeout=60s
cat labs/15-crds/crontab.yaml
kubectl apply -f labs/15-crds/crontab.yaml
kubectl api-resources | grep -i crontab
kubectl get crontabs
kubectl describe crontab my-new-cron-object
```

Why the wait? `kubectl` discovers API types before it sends anything. If you put a CRD and its custom resource in the same file, the CR can be processed before the API server has registered the new kind, giving `no matches for kind "CronTab"`. Creating the CRD first, waiting for `Established`, then creating the CR is the reliable order.

Look at what you just did:

```bash
kubectl get crd crontabs.stable.example.com -o yaml | head -40
kubectl explain crontab.spec
```

The API server now accepts a `CronTab` object with `spec.cronSpec`, `spec.image`, and `spec.replicas`. But nothing runs. No Pods appear. No cron jobs are scheduled. Why? There is no robot.

## Your mission 2: be the robot

We wrote a tiny "pretend operator" - a shell loop that watches CronTabs and reports them. It is not a real controller, but it demonstrates the loop in the most literal way:

```bash
bash scripts/pretend-operator.sh
```

Leave it running. In a second terminal, add another custom resource:

```bash
kubectl apply -f - <<'EOF'
apiVersion: stable.example.com/v1
kind: CronTab
metadata:
  name: second-cron-object
spec:
  cronSpec: "*/5 * * * *"
  image: my-other-cron-image
  replicas: 1
EOF
```

The pretend operator notices it within 5 seconds. That is watch -> react -> repeat. A real operator would now create Deployments, Services, and whatever else the rule promises. Press `Ctrl+C` to stop it.

## What a real operator adds

| Piece | Job |
|-------|-----|
| CRD | defines the new object type |
| controller | watches objects and reconciles |
| domain logic | knows how to create/update/delete the right resources |
| status | writes back what actually happened |

The status part is what separates a toy from an operator. A good operator reports `status.readyReplicas`, conditions, and errors on the custom object itself.

## Challenge

1. Add a new field `paused` (boolean) to the CRD schema. Apply the updated CRD and create a CronTab with `paused: true`. Does the pretend operator know what it means? Why not?
2. In one sentence each, explain what ESO, Prometheus Operator, and cert-manager would do with their custom resources.
3. Look at a real cluster with your other labs running:

```bash
kubectl get crd
kubectl api-resources --api-group=external-secrets.io
kubectl api-resources --api-group=monitoring.coreos.com
```

Clean up:

```bash
kubectl delete -f labs/15-crds/crd.yaml
```

Deleting a CRD deletes all custom resources of that type. Real operators often protect against this with finalizers.

## Check yourself

1. What is the difference between a CRD and a CR?
2. What does a controller do all day?
3. Why does a new custom object appear to "do nothing" after you create it?

<details>
<summary>Show answers</summary>

1. A CRD defines a new API type (the rule/schema). A CR is one instance of that type (the data).
2. It watches for changes, compares desired and actual state, and takes actions to reconcile them, then updates status - forever.
3. Because no controller/operator is watching that type. The API server stores the object, but nothing translates it into real resources.

</details>

---

Next: [16 - Recipe Boxes & Sticker Sheets](16-helm-kustomize.md)
