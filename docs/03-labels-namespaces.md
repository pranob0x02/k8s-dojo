# 03 - Name Tags & Villages: labels, selectors, namespaces

> Time: ~40 minutes | You learn: labels, selectors, annotations, namespaces

## The story

A kingdom has thousands of objects. How do the royal robots find "all the frontend workers" without remembering names? **Name tags.**

- A **label** is a name tag (`app=shop`, `tier=frontend`, `env=dev`). Robots use labels to find and connect things.
- A **selector** is a question about name tags: "give me everything with `tier=frontend`".
- An **annotation** is a sticky note for humans and tools (`owner: you`, `example.com/backup: "true"`). Robots do not use annotations to find things.

A **namespace** is a village inside the kingdom. It groups objects and is the basic unit of "who can see what". Namespaces do **not** isolate the network by default, and they all share the same nodes.

## Grown-up words

- **Label**: key/value used for selection. Values are limited in length and character set.
- **Selector**: a filter expression. Used by Services, Deployments, NetworkPolicies, and `kubectl`.
- **Annotation**: key/value metadata that is not used for selection. Can be large.
- **Namespace**: a logical partition for names and access control.

## Your mission

Create a village and three labelled Pods:

```bash
cat labs/03-labels/pods.yaml
kubectl apply -f labs/03-labels/pods.yaml
kubectl get pods -n playground --show-labels
```

Ask questions with selectors:

```bash
kubectl get pods -n playground -l tier=frontend
kubectl get pods -n playground -l 'env in (dev)'
kubectl get pods -n playground -l app=shop,tier=frontend
kubectl get pods -n playground -l 'tier!=frontend'
```

Change a name tag and remove one:

```bash
kubectl label pod frontend-dev env=prod -n playground --overwrite
kubectl get pods -n playground -l env=prod
kubectl label pod frontend-dev env- -n playground
kubectl get pods -n playground --show-labels
```

Look at an annotation:

```bash
kubectl get pod frontend-dev -n playground -o yaml | grep -A1 annotations
```

Ask "what lives in this village?":

```bash
kubectl get all -n playground
kubectl get pods -A
```

## Why this matters more than it looks

In the next chapters, this will happen:

- A **Deployment** says: "I own Pods with `app=web`."
- A **Service** says: "Send traffic to Pods with `app=web`."
- A **NetworkPolicy** says: "Only Pods with `app=web` may talk to me."

The name tag is the glue. One wrong label and traffic goes nowhere (you will debug exactly this in chapter 06).

Namespaces show up everywhere too:

```bash
kubectl create namespace sandbox
kubectl get pods -n sandbox
kubectl delete namespace sandbox
```

## Challenge

Create a fourth Pod in `playground` with **two** labels: `app=shop` and `tier=backend`. Give it a human annotation `owner=your-name`. Then find it with a selector that combines both labels.

Bonus: select all Pods whose `tier` is **not** `frontend` using `tier!=frontend`.

Clean up the village when you are done:

```bash
kubectl delete namespace playground
```

## Check yourself

1. What is the difference between a label and an annotation?
2. What happens when you delete a namespace?
3. Why do Services need labels at all?

<details>
<summary>Show answers</summary>

1. Labels are indexed and used by selectors to connect objects. Annotations are free-form metadata for humans and tools; they are never used for selection.
2. Everything inside it is deleted (all objects in that namespace). The namespace itself disappears. This is permanent unless you have backups.
3. A Service does not point at Pod names. It uses a label selector to continuously find all Pods that match, so Pods can die and be replaced without updating the Service.

</details>

---

Next: [04 - Hiring Bosses](04-deployments.md)
