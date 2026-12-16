#!/usr/bin/env bash
# Create a local Kubernetes cluster with kind.
source "$(dirname "$0")/lib.sh"
need kind kubectl
title "Creating kind cluster '$CLUSTER'"
if kind get clusters 2>/dev/null | grep -qx "$CLUSTER"; then
  ok "Cluster '$CLUSTER' already exists"
else
  run kind create cluster --name "$CLUSTER" --wait 120s
fi
run kubectl cluster-info --context "kind-$CLUSTER"
run kubectl apply -f "$ROOT/manifests/namespace.yaml"
