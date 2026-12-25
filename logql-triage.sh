#!/usr/bin/env bash
set -euo pipefail

LOKI_URL="${LOKI_URL:-http://127.0.0.1:3100}"
LIMIT="${1:-20}"

query_loki() {
  local title="$1"
  local logql="$2"
  echo "=== ${title} ==="
  curl -sG "${LOKI_URL}/loki/api/v1/query_range" \
    --data-urlencode "query=${logql}" \
    --data-urlencode "limit=${LIMIT}" \
    | grep -o '"values":\[\[[^]]*\]\]' || echo "No matching log entries found."
  echo ""
}

query_loki "1. Failed SSH Logins" '{job="auth_logs"} |= "Failed password"'
query_loki "2. Sudo Escalation Events" '{job="auth_logs"} |= "COMMAND="'
query_loki "3. Kernel Auditd Tampering" '{job="auditd"} |= "sudo_changes"'
