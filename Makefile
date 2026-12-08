CLUSTER ?= k8s-dojo
KIND_CONFIG ?= scripts/kind-config.yaml

.PHONY: help doctor up down reset status ingress metrics clean

help:
	@echo "The Kubernetes Kingdom - make targets"
	@echo ""
	@echo "  make doctor    Check that docker, kind, kubectl and helm are ready"
	@echo "  make up        Create the 3-node kind cluster"
	@echo "  make down      Delete the whole cluster"
	@echo "  make reset     Delete and recreate the cluster (clean slate)"
	@echo "  make status    Show nodes and all pods in the cluster"
	@echo "  make ingress   Install the ingress-nginx controller"
	@echo "  make metrics   Install metrics-server (needed for chapter 12)"
	@echo "  make clean     Delete lab namespaces but keep the cluster"
	@echo ""
	@echo "Cluster name: $(CLUSTER)   Config: $(KIND_CONFIG)"

doctor:
	@echo "Checking your toolbox..."
	@for t in docker kind kubectl helm curl; do \
		if command -v $$t >/dev/null 2>&1; then echo "  [ok]      $$t"; else echo "  [MISSING] $$t"; fi; \
	done
	@docker info >/dev/null 2>&1 && echo "  [ok]      Docker daemon is running" || echo "  [MISSING] Docker daemon is not running"
	@echo ""
	@echo "If something is missing, read docs/00-setup.md."

up:
	kind create cluster --name $(CLUSTER) --config $(KIND_CONFIG)
	kubectl config use-context kind-$(CLUSTER)
	@echo ""
	@kubectl get nodes -o wide
	@echo ""
	@echo "Kingdom ready. Start with docs/01-the-kingdom.md"

down:
	kind delete cluster --name $(CLUSTER)

reset: down up

status:
	@kubectl get nodes -o wide
	@echo ""
	@kubectl get pods -A

ingress:
	kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml
	kubectl label node $(CLUSTER)-control-plane ingress-ready=true --overwrite
	kubectl -n ingress-nginx patch deployment ingress-nginx-controller --type merge \
		-p '{"spec":{"template":{"spec":{"nodeSelector":{"kubernetes.io/os":"linux","ingress-ready":"true"}}}}}'
	kubectl -n ingress-nginx rollout status deployment/ingress-nginx-controller --timeout=180s
	kubectl wait --namespace ingress-nginx --for=condition=ready pod --selector=app.kubernetes.io/component=controller --timeout=180s
	@echo ""
	@echo "The controller is pinned to the control-plane node so host ports 80/443 work."

metrics:
	kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
	@kubectl -n kube-system get deploy metrics-server -o jsonpath='{.spec.template.spec.containers[0].args}' | grep -q kubelet-insecure-tls || \
		kubectl -n kube-system patch deployment metrics-server --type=json \
		-p='[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]'
	@echo "Waiting for metrics-server to become ready..."
	@for i in 1 2 3 4 5 6 7 8 9 10 11 12; do \
		kubectl top nodes >/dev/null 2>&1 && break || sleep 5; \
	done
	@kubectl top nodes || echo "metrics-server is still warming up; try 'kubectl top nodes' again in a minute."

clean:
	-kubectl delete namespace playground --ignore-not-found
	-kubectl delete namespace rbac-lab --ignore-not-found
	-kubectl delete namespace challenges --ignore-not-found
	-kubectl delete namespace zoo --ignore-not-found
	-kubectl delete -f labs/02-pods/ --ignore-not-found
	-kubectl delete -f labs/04-deployments/ --ignore-not-found
	-kubectl delete -f labs/05-workloads/ --ignore-not-found
	-kubectl delete -f labs/06-services/ --ignore-not-found
	-kubectl delete -f labs/07-ingress/ --ignore-not-found
	-kubectl delete -f labs/08-config/ --ignore-not-found
	-kubectl delete -f labs/09-storage/ --ignore-not-found
	-kubectl delete -f labs/10-probes/ --ignore-not-found
	-kubectl delete -f labs/11-scheduling/ --ignore-not-found
	-kubectl delete -f labs/12-autoscaling/ --ignore-not-found
	-kubectl delete -f labs/14-network-policy/ --ignore-not-found
	-kubectl delete -f labs/15-crds/ --ignore-not-found
	-kubectl delete -k labs/16-packaging/kustomize/overlays/dev --ignore-not-found
	-helm uninstall hello --ignore-not-found
	-kubectl delete pvc -l app=db --ignore-not-found
	-kubectl delete priorityclass vip --ignore-not-found
	-kubectl delete secret regcred --ignore-not-found
	-kubectl label nodes -l disk=ssd disk-
	@echo "Labs cleaned. The cluster itself is still running."
