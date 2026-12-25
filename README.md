![Centralized Logging Overview](banner7p1.jpg)

# Centralized Logging Baseline (Loki + Promtail)

A minimal, production-ready centralized logging baseline for Linux hosts (Ubuntu/Debian). Ships `/var/log/auth.log` and `/var/log/audit/audit.log` off-host in real time to an isolated Grafana Loki instance with 30-day automatic retention.

## Architecture & Controls

- `Ship Audit & Auth` — Streams `/var/log/auth.log` and `/var/log/audit/audit.log` off-host live before local logs can be tampered with.
- `Localhost Binding` — Binds Loki strictly to `127.0.0.1:3100` so port `3100` is never exposed to the public internet.
- `Retention Limits` — Enforces `retention_period: 720h` (30 days) via the Loki compactor to prevent disk exhaustion.
- `Low Cardinality` — Uses static labels (`job`, `env`) to keep LogQL queries fast without index bloat.
- `Least Privilege` — Runs Promtail with read-only access (`adm` group + ACL) rather than `root`.

---

## Step 01 — Deploy & Isolate Loki

![Step 01 Deploy Loki](banner7p2.jpg)

Run on your dedicated logging server (or locally for single-host testing):

```bash
git clone [https://github.com/KerlixOS/loki-promtail-baseline.git](https://github.com/KerlixOS/loki-promtail-baseline.git)
cd loki-promtail-baseline
docker compose up -d
docker compose ps
```

Verify Loki is ready on localhost:

```bash
curl -s [http://127.0.0.1:3100/ready](http://127.0.0.1:3100/ready)
# Expected output: ready
```

> **Production Note:** For multi-server deployments, keep port `3100` off public interfaces and connect remote Promtail agents over WireGuard, Tailscale, or an authenticated TLS reverse proxy.

---

## Step 02 — Configure & Start Promtail

![Step 02 Configure Promtail](banner7p3.jpg)

Update `clients[0].url` in `promtail-config.yaml` to point to your Loki server's private IP (keep `127.0.0.1` for local testing), then run:

```bash
chmod +x install-promtail.sh logql-triage.sh
sudo ./install-promtail.sh
```

Check service status:

```bash
sudo systemctl is-active promtail
```

---

## Step 03 — Verify & Query (LogQL Triage)

![Step 03 Verify and Query](banner7p4.jpg)

Run the built-in triage script against Loki:

```bash
./logql-triage.sh
```

Or run these LogQL queries directly in Grafana Explore:

```logql
# 1. Failed SSH Logins
{job="auth_logs"} |= "Failed password"

# 2. Sudo Escalation Events
{job="auth_logs"} |= "COMMAND="

# 3. Kernel Auditd Tampering (pairs with KerlixOS/linux-auditd-baseline)
{job="auditd"} |= "sudo_changes"
```
