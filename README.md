# Shift Left, Guard Right: Kubernetes Security with Kyverno and Falco

This is the demo repo for the talk **"Shift Left, Guard Right: Kubernetes Security with Kyverno and Falco"**.
Gangadhar Ure (CloudAdhar) gave it at the Observability Hackathon, Grafana & Friends Mumbai, on 19 Dec 2026.

The demo uses two CNCF Graduated projects, one for each layer of defence:

```
   SHIFT LEFT (before deploy)                          GUARD RIGHT (at runtime)
 ┌──────────────────────────────────────────┐      ┌──────────────────────────────────┐
 code ──► CI: kyverno apply ──► Admission: Kyverno ──► Runtime: Falco ──► Alert: Falcosidekick
          (fail the PR)          (block / mutate)       (syscalls, eBPF)    (Slack / Loki / Grafana)
```

| Layer | Tool | What it does in this repo |
|---|---|---|
| Shift Left | **Kyverno** (1.20+, CEL policies) | It runs 3 `ValidatingPolicy` checks: no `:latest`, no root user, and CPU/memory limits required. It also runs 1 `MutatingPolicy` that adds `allowPrivilegeEscalation: false`. |
| Shift Left in CI | **Kyverno CLI** | A GitHub Action runs the same policies on every push. A bad manifest fails the build. |
| Guard Right | **Falco** | Falco's default rules plus 2 custom rules catch a shell in a container, a read of `/etc/shadow`, and a package manager running in a live container. |
| Alerting | **Falcosidekick** | This shows a live web UI. It can also forward alerts to Slack, Loki or Grafana. |

---

## Prerequisites

You need macOS, Linux or WSL2, with Docker Desktop running and about 4 GB of RAM to spare.

```bash
brew install kind kubectl helm kyverno     # kyverno CLI is optional (CI demo)
```

## Quick start

```bash
git clone https://github.com/cloudadhar/k8s-shift-left-guard-right.git
cd k8s-shift-left-guard-right

make setup        # kind cluster + Kyverno + policies + Falco (~5-8 min, do this BEFORE the talk)
make demo         # both demos end to end
```

To run it live on stage, use two terminals:

```bash
# Terminal 1 (the demo, one command at a time, press Enter)
make demo-live

# Terminal 2 (live alerts)
make falco-logs          # or:  make ui   → http://localhost:2802  (admin / admin)
```

To run it again from a clean state, run `make reset`. To delete everything, run `make clean`.

---

## Demo 1: Shift Left with Kyverno (`make demo-kyverno`)

| Step | What you run | What the audience sees |
|---|---|---|
| 1 | `kubectl get validatingpolicies,mutatingpolicies` | The policies are plain YAML with short CEL expressions, the same language Kubernetes uses. |
| 2 | `kubectl apply -f manifests/bad/` | The apply is **rejected** with 3 clear messages: `:latest`, root, and no limits. |
| 3 | `kubectl apply -f manifests/good/` | The apply is **allowed**. The good manifest uses a pinned tag, runs as UID 101 and sets limits. |
| 4 | Look at the running Pod | `allowPrivilegeEscalation: false` appears, even though we never wrote it. That is the **mutate** policy. |
| 5 | `kubectl get policyreport -n demo` | Every check shows up in a report that you can audit. |
| 6 | `kyverno apply policies/ --resource manifests/bad/` | The **same policies** fail in CI with exit code 1, so the pipeline stops. |

The policies apply to the `demo` namespace only, so they never block Falco, Kyverno or `kube-system`.
In a real cluster, start a policy with `validationActions: [Audit]`, read the reports, then switch it to `[Deny]`.

> **Kyverno 1.20+:** the policies use the new CEL-based types (`policies.kyverno.io/v1` `ValidatingPolicy` and `MutatingPolicy`). Kyverno 1.20 no longer accepts the legacy `kyverno.io/v1` `ClusterPolicy` for create or update. See the [migration guide](https://kyverno.io/docs/guides/migration-to-cel/).

## Demo 2: Guard Right with Falco (`make demo-falco`)

The target is `playground/legacy-app`, a root Pod in a namespace without guardrails. Many real clusters have namespaces like this.

| Step | "Attacker" action | Falco rule that fires |
|---|---|---|
| 2 | `kubectl exec ... sh -c "id && hostname"` | `Shell spawned in container`, a custom rule in `falco/values.yaml` |
| 3 | `kubectl exec ... cat /etc/shadow` | `Read sensitive file untrusted`, from Falco's default rules |
| 4 | `kubectl exec ... apk add curl` | `Package manager run in container`, a custom rule |

Each alert includes the user, the command, the Pod, the namespace and the image. Falcosidekick shows them in its UI and can send them to Slack, Loki or Grafana. To try that, uncomment the Slack block in `falco/values.yaml`.

## Optional (skip it for a simple demo): Falco alerts in Grafana (Loki)

This shows security events next to your app logs and metrics, in the same Grafana. It reuses the
[grafana-workshop](https://github.com/cloudadhar/grafana-workshop) Docker Compose stack (Loki on `:3100`, Grafana on `:3000`).

```bash
cd ~/grafana-workshop && docker compose up -d        # Loki + Grafana on your Mac
cd ~/projects/k8s-shift-left-guard-right
make grafana        # Falcosidekick → Loki, and imports the "Falco Security Alerts" dashboard
make demo-falco     # generate alerts
```

Open **http://localhost:3000/d/falco-alerts** (admin / admin). The dashboard has an alert count, alerts per minute by priority, the top rules and a live log panel.
In **Explore → Loki**, try `{source="syscall"}`, `{priority="Critical"}` or `{rule="Shell spawned in container"}`.

Falcosidekick runs inside the kind cluster and reaches Loki on your Mac through `host.docker.internal:3100` (Docker Desktop).

---

## Repo layout

```
policies/                    Kyverno ValidatingPolicy + MutatingPolicy (CEL)
manifests/bad/               the "day one" deployment (blocked)
manifests/good/              same app with guardrails (allowed)
manifests/playground/        root Pod used as the Falco demo target
falco/values.yaml            Falco Helm values: modern eBPF, Falcosidekick UI, custom rules
grafana/                     Grafana dashboard for Falco alerts (Loki)
scripts/                     setup + demo scripts (DEMO_PAUSE=1 for step-by-step)
.github/workflows/           Kyverno CLI policy check on every push / PR
```

## DevSecOps checklist: start on Monday

- [ ] Run containers as non-root
- [ ] Pin image tags (better: pin by digest)
- [ ] Set CPU and memory limits
- [ ] Kyverno policies in **Audit** mode, read the reports, then switch to **Enforce**
- [ ] Run the same policies in CI (`kyverno apply`)
- [ ] Falco with its default rules on every cluster
- [ ] Send alerts somewhere a human looks (Slack, Grafana)

Start small: add one guardrail per sprint, measure it, then tighten.

## Troubleshooting

- **No Falco alerts in Grafana.** Check Falcosidekick's logs: `kubectl logs -n falco deploy/falco-falcosidekick | grep -i loki`. If you see `no such host` for `host.docker.internal`, use your Mac's IP instead (`ipconfig getifaddr en0`) in `scripts/04-grafana.sh`, then run `make grafana` again.

- **The Falco Pod is in CrashLoopBackOff on kind.** The modern eBPF probe needs a kernel of version 5.8 or later with BTF. Update Docker Desktop, or try `--set driver.kind=ebpf`.
- **No Falco alerts appear.** Wait 5 to 10 seconds, then run `make falco-logs`. Falco loads its rules after it starts.
- **`policyreport` is empty.** Reports come from a background scan. Wait about a minute.
- **The bad deployment was allowed.** Check that the policies exist (`kubectl get validatingpolicies,mutatingpolicies`) and that you deployed it to the `demo` namespace.
- **`ClusterPolicy ... Kyverno v1.20 removed execution of legacy kyverno.io policy types`.** You are applying an old policy file. Pull the latest version of this repo, which uses `ValidatingPolicy` and `MutatingPolicy`.

## Links

- Kyverno: https://kyverno.io · Policy library: https://kyverno.io/policies/
- Falco: https://falco.org · Rules: https://falco.org/docs/rules/
- Falcosidekick: https://github.com/falcosecurity/falcosidekick
- YouTube: https://youtube.com/@cloudadhar · LinkedIn: https://linkedin.com/in/gangadharure
