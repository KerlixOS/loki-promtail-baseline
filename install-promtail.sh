#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_SRC="${SCRIPT_DIR}/promtail-config.yaml"
CONFIG_DST="/etc/promtail/config.yml"

if [[ $EUID -ne 0 ]]; then
  echo "[ERROR] Run as root: sudo $0"
  exit 1
fi

apt-get update -qq
apt-get install -y -qq apt-transport-https software-properties-common wget gpg acl

mkdir -p /etc/apt/keyrings
wget -q -O - https://apt.grafana.com/gpg.key | gpg --dearmor > /etc/apt/keyrings/grafana.gpg
echo "deb [signed-by=/etc/apt/keyrings/grafana.gpg] https://apt.grafana.com stable main" \
  > /etc/apt/sources.list.d/grafana.list

apt-get update -qq
apt-get install -y -qq promtail

install -d -m 0750 -o promtail -g adm /var/lib/promtail
install -m 0640 -o root -g promtail "$CONFIG_SRC" "$CONFIG_DST"

# Least-privilege read access to auth.log and audit.log
usermod -aG adm promtail
if [[ -d /var/log/audit ]]; then
  setfacl -m u:promtail:rx /var/log/audit
  [[ -f /var/log/audit/audit.log ]] && setfacl -m u:promtail:r /var/log/audit/audit.log
fi

systemctl enable --now promtail
systemctl is-active --quiet promtail && echo "[OK] Promtail is active and streaming security logs."
