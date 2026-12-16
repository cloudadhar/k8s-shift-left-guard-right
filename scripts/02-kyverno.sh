#!/usr/bin/env bash
# Install Kyverno and the demo policies.
source "$(dirname "$0")/lib.sh"
need helm kubectl
title "Installing Kyverno"
run helm repo add kyverno https://kyverno.github.io/kyverno/ --force-update
run helm upgrade --install kyverno kyverno/kyverno -n kyverno --create-namespace --wait --timeout 5m
title "Applying policies (Enforce mode, namespace 'demo' only)"
run kubectl apply -f "$ROOT/policies/"
say "Waiting for policies to become Ready..."
kubectl wait --for=condition=Ready validatingpolicies,mutatingpolicies --all --timeout=120s >/dev/null 2>&1 || sleep 10
run kubectl get validatingpolicies,mutatingpolicies
