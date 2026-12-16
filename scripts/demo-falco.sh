#!/usr/bin/env bash
# GUARD RIGHT: Falco detects suspicious behaviour at runtime.
source "$(dirname "$0")/lib.sh"

title "1. A legacy app in a namespace with no guardrails (runs as root)"
run kubectl apply -f "$ROOT/manifests/playground/legacy-app.yaml"
run kubectl wait --for=condition=Ready pod/legacy-app -n playground --timeout=120s

say "Open a second terminal now and run:  make falco-logs   (or  make ui  for the dashboard)"
if [[ "$DEMO_PAUSE" == "1" ]]; then read -r -p "  (Enter when ready)" _ </dev/tty; fi

title "2. 'Attacker' opens a shell inside the container"
run kubectl exec -n playground legacy-app -- sh -c "id && hostname"

title "3. 'Attacker' reads the password file"
run kubectl exec -n playground legacy-app -- cat /etc/shadow

title "4. 'Attacker' installs tools inside the running container"
run kubectl exec -n playground legacy-app -- apk add --no-cache curl >/dev/null || \
  warn "apk could not download (no internet?) but Falco still saw the package manager start."

title "5. What Falco saw (last alerts)"
sleep 3
run bash -c "kubectl logs -n falco -l app.kubernetes.io/name=falco -c falco --since=2m --tail=200 \
  | grep -E 'Shell in container|Package manager|Sensitive file|sensitive file' | tail -n 10 \
  || echo 'No alerts yet: wait a few seconds and run  make falco-logs'"
ok "Guard Right demo done. Each alert above can go to Slack / Loki / Grafana via Falcosidekick."
