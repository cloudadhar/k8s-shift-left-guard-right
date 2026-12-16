# Shift Left, Guard Right: Kubernetes Security with Kyverno and Falco
# Usage: make help
SHELL   := /bin/bash
CLUSTER ?= shift-left
export CLUSTER

.PHONY: help check cluster kyverno falco setup demo-kyverno demo-falco demo demo-live falco-logs ui grafana ci-check reset clean

help:  ## show targets
	@grep -E '^[a-z-]+:.*##' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

check:  ## check docker, kind, kubectl, helm
	@./scripts/00-check.sh
cluster:  ## create the kind cluster + demo namespace
	@./scripts/01-cluster.sh
kyverno:  ## install Kyverno + apply the policies
	@./scripts/02-kyverno.sh
falco:  ## install Falco + Falcosidekick UI
	@./scripts/03-falco.sh

setup: check cluster kyverno falco  ## everything, end to end (do this BEFORE the talk)

demo-kyverno:  ## SHIFT LEFT demo: block bad YAML, mutate, CI check
	@./scripts/demo-kyverno.sh
demo-falco:  ## GUARD RIGHT demo: shell, /etc/shadow, package manager
	@./scripts/demo-falco.sh
demo: demo-kyverno demo-falco  ## both demos
demo-live:  ## both demos, one command at a time (press Enter)
	@DEMO_PAUSE=1 ./scripts/demo-kyverno.sh
	@DEMO_PAUSE=1 ./scripts/demo-falco.sh

falco-logs:  ## follow live Falco alerts (run in a second terminal)
	kubectl logs -n falco -l app.kubernetes.io/name=falco -c falco -f --max-log-requests 10
ui:  ## open Falcosidekick UI on http://localhost:2802 (login admin / admin)
	kubectl port-forward -n falco svc/falco-falcosidekick-ui 2802:2802

grafana:  ## send Falco alerts to Loki + import the Grafana dashboard (needs ~/grafana-workshop running)
	@./scripts/04-grafana.sh

ci-check:  ## run the CI policy check locally with the kyverno CLI
	kyverno apply policies/ --resource manifests/good/ --table
	! kyverno apply policies/ --resource manifests/bad/ --table

reset:  ## remove demo workloads so you can run the demos again
	-kubectl delete -f manifests/good/deployment.yaml --ignore-not-found
	-kubectl delete -f manifests/playground/legacy-app.yaml --ignore-not-found

clean:  ## delete the kind cluster
	kind delete cluster --name $(CLUSTER)
