#!/usr/bin/env bash
# Check prerequisites.
source "$(dirname "$0")/lib.sh"
title "Checking tools"
need docker kind kubectl helm
docker info >/dev/null 2>&1 || { fail "Docker is not running. Start Docker Desktop."; exit 1; }
ok "docker, kind, kubectl, helm found and Docker is running"
if command -v kyverno >/dev/null 2>&1; then ok "kyverno CLI found ($(kyverno version 2>/dev/null | head -1))"
else warn "kyverno CLI not found (optional, for the CI demo): brew install kyverno"; fi
