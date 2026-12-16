#!/usr/bin/env bash
# Optional: Falco alerts -> Loki -> Grafana, using the grafana-workshop Docker Compose stack.
source "$(dirname "$0")/lib.sh"
need curl helm kubectl
GRAFANA="${GRAFANA:-http://localhost:3000}"
LOKI="${LOKI:-http://localhost:3100}"

title "Checking the Grafana + Loki stack (grafana-workshop)"
if ! curl -sf "$LOKI/ready" >/dev/null; then
  fail "Loki is not reachable on $LOKI."
  say  "Start it first:  cd ~/grafana-workshop && docker compose up -d"
  exit 1
fi
ok "Loki is ready"
curl -sf "$GRAFANA/api/health" >/dev/null && ok "Grafana is up" || { fail "Grafana is not reachable on $GRAFANA"; exit 1; }

title "Pointing Falcosidekick at Loki"
run helm upgrade --install falco falcosecurity/falco -n falco -f "$ROOT/falco/values.yaml" \
  --set falcosidekick.config.loki.hostport=http://host.docker.internal:3100 \
  --set falcosidekick.config.loki.minimumpriority=debug --wait --timeout 10m

title "Importing the 'Falco Security Alerts' dashboard"
payload=$(printf '{"dashboard":%s,"overwrite":true}' "$(cat "$ROOT/grafana/falco-alerts-dashboard.json")")
curl -sf -u "${GRAFANA_USER:-admin}:${GRAFANA_PASSWORD:-admin}" -H 'Content-Type: application/json' \
  -X POST "$GRAFANA/api/dashboards/db" -d "$payload" >/dev/null \
  && ok "Dashboard imported: $GRAFANA/d/falco-alerts" \
  || fail "Import failed. Import grafana/falco-alerts-dashboard.json by hand (Dashboards → New → Import)."

say "Now run:  make demo-falco   and watch the dashboard (refresh 10s)."
say "In Explore → Loki, try:  {source=\"syscall\"}   or   {priority=\"Critical\"}"
