# kubectl cheat sheet

Everything here assumes you are in the `k8s-dojo` repo and your context is `kind-k8s-dojo`.

## Context and cluster

```bash
kubectl config current-context
kubectl config get-contexts
kubectl config use-context kind-k8s-dojo
kubectl cluster-info
kubectl get nodes -o wide
kubectl version
kubectl api-resources
kubectl api-versions
```

## Looking around

```bash
kubectl get pods
kubectl get pods -A
kubectl get pods -n kube-system
kubectl get nodes
kubectl get namespaces
kubectl get all
kubectl get all -n zoo
kubectl get pods -o wide
kubectl get pod <name> -o yaml
kubectl get pod <name> -o json
kubectl get pods --show-labels
kubectl get pods --sort-by=.metadata.creationTimestamp
```

Useful output formats:

```bash
kubectl get pod <name> -o jsonpath='{.status.podIP}'; echo
kubectl get pod <name> -o jsonpath='{.spec.containers[*].image}'; echo
kubectl get pods -o custom-columns=NAME:.metadata.name,STATUS:.status.phase,NODE:.spec.nodeName
kubectl get events --sort-by=.lastTimestamp
kubectl get events -A --sort-by=.lastTimestamp
```

## Create, change, delete

```bash
kubectl apply -f file.yaml
kubectl apply -f dir/
kubectl apply -k overlays/dev/
kubectl create -f file.yaml
kubectl replace -f file.yaml
kubectl delete -f file.yaml
kubectl delete pod <name>
kubectl delete pods -l app=web
kubectl create namespace sandbox
kubectl delete namespace sandbox
kubectl edit deployment web
kubectl patch deployment web -p '{"spec":{"replicas":3}}'
kubectl create deployment web --image=nginx:1.27-alpine --replicas=2
kubectl run tmp --image=busybox:1.36 --restart=Never -- sleep 3600
kubectl explain pod.spec.containers
kubectl explain deployment.spec.strategy --recursive
kubectl diff -f file.yaml
```

## Debugging

```bash
kubectl get pods
kubectl describe pod <name>
kubectl describe node <name>
kubectl describe deployment <name>
kubectl logs <pod>
kubectl logs <pod> -c <container>
kubectl logs <pod> -f
kubectl logs <pod> --previous
kubectl logs -l app=web --tail=50
kubectl exec -it <pod> -- sh
kubectl exec <pod> -- env
kubectl port-forward pod/<pod> 8080:80
kubectl port-forward service/<svc> 8080:80
kubectl debug <pod> -it --image=busybox:1.36 --target=<container>
kubectl auth can-i list pods --as=system:serviceaccount:<ns>:<sa>
kubectl auth can-i --list -n <ns> --as=system:serviceaccount:<ns>:<sa>
kubectl api-resources | grep <word>
kubectl top nodes
kubectl top pods
```

## Labels and selectors

```bash
kubectl get pods -l app=web
kubectl get pods -l 'tier in (frontend,backend)'
kubectl get pods -l app=shop,tier=frontend
kubectl get pods -l 'env!=prod'
kubectl label pod <name> env=prod --overwrite
kubectl label pod <name> env-
kubectl annotate pod <name> owner=me
```

## Rollouts and scaling

```bash
kubectl rollout status deployment/web
kubectl rollout history deployment/web
kubectl rollout undo deployment/web
kubectl rollout undo deployment/web --to-revision=1
kubectl rollout restart deployment/web
kubectl set image deployment/web web=nginx:1.28-alpine
kubectl scale deployment web --replicas=5
kubectl autoscale deployment web --min=1 --max=5 --cpu-percent=50
```

## Services and ingress

```bash
kubectl get services
kubectl get svc <name> -o yaml
kubectl get endpointslices
kubectl get endpointslices -l kubernetes.io/service-name=<svc>
kubectl get ingress
kubectl describe ingress <name>
kubectl get ingressclass
kubectl get pods -n ingress-nginx
kubectl logs -n ingress-nginx -l app.kubernetes.io/component=controller --tail=50
```

## Config and secrets

```bash
kubectl get configmaps
kubectl get configmap <name> -o yaml
kubectl create configmap app-config --from-literal=APP_COLOR=blue
kubectl create configmap app-config --from-file=greeting.txt
kubectl get secrets
kubectl get secret <name> -o yaml
kubectl get secret <name> -o jsonpath='{.data.password}' | base64 -d; echo
kubectl create secret generic db-secret --from-literal=password=secret
kubectl create secret generic api-key --from-literal=token=abc --dry-run=client -o yaml
```

## Storage

```bash
kubectl get pv
kubectl get pvc
kubectl get pvc -A
kubectl get storageclass
kubectl describe pvc <name>
kubectl get pods -o wide
```

## Workload objects

```bash
kubectl get deployments,replicasets,pods
kubectl get statefulsets,pods
kubectl get daemonsets
kubectl get jobs
kubectl get cronjobs
kubectl create job hello --image=busybox:1.36 -- echo hello
kubectl create cronjob hello --image=busybox:1.36 --schedule="*/1 * * * *" -- echo hello
```

## Nodes, maintenance, disruption

```bash
kubectl cordon <node>
kubectl uncordon <node>
kubectl drain <node> --ignore-daemonsets --delete-emptydir-data
kubectl taint nodes <node> key=value:NoSchedule
kubectl taint nodes <node> key=value:NoSchedule-
kubectl get pdb
kubectl get pdb -A
```

## Helm and Kustomize

```bash
helm template my-release ./chart
helm install my-release ./chart
helm upgrade my-release ./chart --set replicaCount=4
helm history my-release
helm rollback my-release 1
helm list
helm uninstall my-release
helm get manifest my-release

kubectl kustomize overlays/dev
kubectl apply -k overlays/dev
kubectl delete -k overlays/dev
```

## Handy aliases

```bash
alias k=kubectl
alias kgp='kubectl get pods'
alias kgpa='kubectl get pods -A'
alias kd='kubectl describe'
alias kl='kubectl logs'
alias ke='kubectl exec -it'
```

## When you are stuck

```bash
kubectl get pods -A
kubectl get events -A --sort-by=.lastTimestamp | tail -30
kubectl get pod <name> -o wide
kubectl describe pod <name>
kubectl logs <name> --previous
```

See [troubleshooting.md](troubleshooting.md) for the full decision tree.
