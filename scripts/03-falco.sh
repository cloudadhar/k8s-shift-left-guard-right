#!/usr/bin/env bash
# Install Falco + Falcosidekick + Web UI.
source "$(dirname "$0")/lib.sh"
need helm kubectl
title "Installing Falco (modern eBPF) + Falcosidekick UI"
run helm repo add falcosecurity https://falcosecurity.github.io/charts --force-update
run helm upgrade --install falco falcosecurity/falco -n falco --create-namespace \
  -f "$ROOT/falco/values.yaml" --wait --timeout 10m
run kubectl get pods -n falco
ok "Falco is running. Live alerts:  make falco-logs   |   Web UI:  make ui"
