#!/usr/bin/env bash
# Shared helpers for the demo scripts.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLUSTER="${CLUSTER:-shift-left}"
# DEMO_PAUSE=1 -> print each command and wait for <Enter> before running it (live on stage)
DEMO_PAUSE="${DEMO_PAUSE:-0}"

if [[ -t 1 ]]; then
  C_RESET=$'\e[0m'; C_BOLD=$'\e[1m'; C_CYAN=$'\e[36m'; C_GREEN=$'\e[32m'
  C_RED=$'\e[31m'; C_YELLOW=$'\e[33m'; C_DIM=$'\e[2m'
else
  C_RESET=""; C_BOLD=""; C_CYAN=""; C_GREEN=""; C_RED=""; C_YELLOW=""; C_DIM=""
fi

title() { echo; echo "${C_BOLD}${C_CYAN}==> $*${C_RESET}"; }
ok()    { echo "${C_GREEN}✔ $*${C_RESET}"; }
warn()  { echo "${C_YELLOW}! $*${C_RESET}"; }
fail()  { echo "${C_RED}✘ $*${C_RESET}"; }
say()   { echo "${C_DIM}# $*${C_RESET}"; }

# run <command...>: show the command, optionally pause, then run it
run() {
  echo "${C_BOLD}\$ $*${C_RESET}" >&2
  if [[ "$DEMO_PAUSE" == "1" ]]; then read -r -p "  (Enter to run)" _ </dev/tty >&2; fi
  "$@"
}

# expect_fail <command...>: run a command that SHOULD fail (e.g. blocked by Kyverno)
expect_fail() {
  echo "${C_BOLD}\$ $*${C_RESET}" >&2
  if [[ "$DEMO_PAUSE" == "1" ]]; then read -r -p "  (Enter to run)" _ </dev/tty >&2; fi
  if "$@"; then fail "Expected this to be blocked, but it was allowed."; return 1; fi
  ok "Blocked, as expected."
}

need() {
  for bin in "$@"; do
    command -v "$bin" >/dev/null 2>&1 || { fail "'$bin' not found. See README → Prerequisites."; exit 1; }
  done
}
