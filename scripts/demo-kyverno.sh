#!/usr/bin/env bash
# SHIFT LEFT: Kyverno blocks risky YAML and fixes safe defaults.
source "$(dirname "$0")/lib.sh"

title "1. The policies (plain YAML + CEL expressions)"
run kubectl get validatingpolicies,mutatingpolicies

title "2. Deploy the 'day one' deployment: nginx:latest, root, no limits"
say "Kyverno should reject this at admission time with a clear message."
expect_fail kubectl apply -f "$ROOT/manifests/bad/deployment.yaml"

title "3. Deploy the same app with guardrails"
run kubectl apply -f "$ROOT/manifests/good/deployment.yaml"
run kubectl rollout status deployment/web-good -n demo --timeout=120s

title "4. Mutate: Kyverno added a safe default we did not write"
say "allowPrivilegeEscalation was NOT in our YAML. Kyverno added it."
run kubectl get pods -n demo -l app=web-good \
  -o jsonpath='{.items[0].spec.containers[0].securityContext}{"\n"}'

title "5. Policy reports (audit trail of every check)"
run kubectl get policyreport -n demo || warn "Reports appear after the background scan (about 1 minute)."

title "6. Same policies in CI, before anything reaches the cluster"
if command -v kyverno >/dev/null 2>&1; then
  say "Good manifest: passes"
  run kyverno apply "$ROOT/policies/" --resource "$ROOT/manifests/good/deployment.yaml"
  say "Bad manifest: fails (exit code 1 = pipeline stops)"
  expect_fail kyverno apply "$ROOT/policies/" --resource "$ROOT/manifests/bad/deployment.yaml"
else
  warn "kyverno CLI not installed locally. Install with: brew install kyverno"
  say "The GitHub Action in .github/workflows/policy-check.yml runs this on every PR."
fi
ok "Shift Left demo done."
