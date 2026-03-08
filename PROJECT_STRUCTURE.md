# Project Directory Structure

## Complete File Tree

```
enter-the-metrics/
├── docker-compose.yml                          # Main orchestration file - MODIFIED
├── README.md                                   # Original README
├── README_NETWORK_MANAGEMENT.md                # New comprehensive documentation - NEW
│
├── prometheus/
│   └── config/
│       ├── prometheus.yml                      # Prometheus configuration - MODIFIED
│       └── alerts.yml                          # Alert rules - NEW
│
├── alertmanager/                               # NEW DIRECTORY
│   └── config/
│       └── alertmanager.yml                    # Alertmanager configuration - NEW
│
├── grafana/
│   ├── data/                                   # Persistent storage (not in Git)
│   ├── logs/                                   # Log directory
│   └── config/
│       └── provisioning/
│           ├── datasources/
│           │   ├── prometheus.yml              # Existing
│           │   └── loki.yml                    # Existing
│           └── dashboards/
│               ├── performance_overview.yml    # Existing
│               ├── network_management.yml      # Dashboard provisioning - NEW
│               └── files/
│                   └── network_management_dashboard.json  # Dashboard JSON - NEW
│
├── loki/
│   └── config/
│       └── loki-config.yml                     # Existing
│
├── promtail/
│   └── config/
│       └── promtail-config.yml                 # Existing
│
├── syslog-ng/
│   └── config/
│       └── syslog-ng.conf                      # Existing
│
├── snmp-exporter/
│   └── config/
│       └── snmp.yml                            # Existing
│
└── docs/                                       # Existing documentation
    └── img/                                    # Existing images
```

## Files Created/Modified

### NEW Files (8 files)
1. `alertmanager/config/alertmanager.yml` - Severity-based routing configuration
2. `prometheus/config/alerts.yml` - 14 alert rules for fault management
3. `grafana/config/provisioning/dashboards/network_management.yml` - Dashboard provisioning
4. `grafana/config/provisioning/dashboards/files/network_management_dashboard.json` - Main dashboard
5. `README_NETWORK_MANAGEMENT.md` - Comprehensive architecture documentation
6. `PROJECT_STRUCTURE.md` - This file

### MODIFIED Files (2 files)
1. `docker-compose.yml` - Added Alertmanager, renamed network, added comments
2. `prometheus/config/prometheus.yml` - Enabled Alertmanager, added alert rules

### UNCHANGED Files
- All Loki, Promtail, Syslog-ng, SNMP Exporter configurations remain as original
- Existing Grafana dashboards preserved
- Original README.md preserved

## Configuration File Relationships

```
docker-compose.yml
├── Defines services and network topology
├── Mounts configuration files into containers
└── Creates "monitoring" Docker network

prometheus/config/prometheus.yml
├── Defines scrape targets (Node Exporter, cAdvisor, etc.)
├── References prometheus/config/alerts.yml
└── Sends alerts to alertmanager:9093

prometheus/config/alerts.yml
├── Contains 14 alert rule definitions
├── Evaluated by Prometheus every 15 seconds
└── Triggered alerts sent to Alertmanager

alertmanager/config/alertmanager.yml
├── Routes alerts by severity (critical, warning, info)
├── Implements inhibition rules for correlation
└── Defines receiver endpoints

grafana/config/provisioning/datasources/
├── prometheus.yml - Connects Grafana to Prometheus
└── loki.yml - Connects Grafana to Loki

grafana/config/provisioning/dashboards/
├── network_management.yml - Provisions dashboard directory
└── files/network_management_dashboard.json - Dashboard definition
```

## Network Architecture

```
┌─────────────────────────────────────────────────────────┐
│              Docker Network: "monitoring"                │
│         (Simulates Out-of-Band Management VLAN)          │
├─────────────────────────────────────────────────────────┤
│                                                           │
│  ┌──────────┐  ┌──────────────┐  ┌──────────────┐      │
│  │ Grafana  │  │  Prometheus  │  │ Alertmanager │      │
│  │  :3000   │  │    :9090     │  │    :9093     │      │
│  │(Console) │  │ (NMS Manager)│  │(Trap Receiver)│      │
│  └────┬─────┘  └──────┬───────┘  └──────┬───────┘      │
│       │               │                   │               │
│       │ Queries       │ Scrapes          │ Receives      │
│       │               │                   │ Alerts        │
│       ▼               ▼                   ▲               │
│  ┌─────────┐    ┌──────────┐       ┌────┴─────┐        │
│  │  Loki   │    │   Node   │       │Prometheus│        │
│  │ :3100   │    │ Exporter │       │ (sends   │        │
│  │ (Logs)  │    │  :9100   │       │ alerts)  │        │
│  └────▲────┘    │ (Agent)  │       └──────────┘        │
│       │         └──────────┘                             │
│       │                                                   │
│  ┌────┴────┐   ┌──────────┐   ┌──────────────┐         │
│  │Promtail │   │ cAdvisor │   │SNMP Exporter │         │
│  │ :1514   │   │  :8080   │   │    :9116     │         │
│  │ :9080   │   │ (Agent)  │   │   (Gateway)  │         │
│  └────▲────┘   └──────────┘   └──────────────┘         │
│       │                                                   │
│  ┌────┴────┐                                             │
│  │Syslog-ng│                                             │
│  │:514 :601│                                             │
│  └─────────┘                                             │
│                                                           │
└─────────────────────────────────────────────────────────┘
```

## Alert Flow

```
1. Prometheus scrapes metrics from exporters (every 15s)
2. Prometheus evaluates alert rules (every 15s)
3. If threshold exceeded → Alert fires
4. Prometheus sends alert to Alertmanager
5. Alertmanager applies routing rules based on severity:
   - critical → immediate notification (no grouping)
   - warning → grouped (30s wait, 5min interval)
   - info → aggregated (5min wait, 10min interval)
6. Alertmanager applies inhibition rules (prevents alert storms)
7. Alerts sent to configured receivers (webhook, email, etc.)
```

## Startup Sequence

```
docker compose up -d

1. Network created: "monitoring"
2. Services start in dependency order:
   - Loki
   - Promtail (depends on Loki ready)
   - Syslog-ng (depends on Promtail ready)
   - Prometheus
   - Alertmanager
   - Node Exporter
   - cAdvisor
   - SNMP Exporter
   - Grafana
3. Grafana auto-provisions:
   - Datasources (Prometheus, Loki)
   - Dashboards (Network Management)
4. Prometheus starts scraping exporters
5. Prometheus loads alert rules
6. Alertmanager registers with Prometheus
7. System ready for monitoring
```

## Port Mapping Summary

| Service | Internal Port | External Port | Protocol |
|---------|--------------|---------------|----------|
| Grafana | 3000 | 3000 | HTTP |
| Prometheus | 9090 | 9090 | HTTP |
| Alertmanager | 9093 | 9093 | HTTP |
| Loki | 3100 | 3100 | HTTP |
| Promtail | 1514, 9080 | 1514, 9080 | TCP |
| Node Exporter | 9100 | 9100 | HTTP |
| cAdvisor | 8080 | 8080 | HTTP |
| SNMP Exporter | 9116 | 9116 | HTTP |
| Syslog-ng | 514, 601 | 514, 601 | UDP/TCP |

## Volume Mounts

```
grafana/data/          → /var/lib/grafana          (persistent DB)
grafana/logs/          → /var/log/grafana          (logs)
grafana/config/        → /etc/grafana/provisioning (configs)
prometheus/config/     → /etc/prometheus/          (configs)
alertmanager/config/   → /etc/alertmanager/        (configs)
loki/config/           → /etc/loki/                (configs)
promtail/config/       → /etc/promtail/            (configs)
syslog-ng/config/      → /etc/syslog-ng/           (configs)
snmp-exporter/config/  → /config/                  (configs)
```

## Environment Variables (Security)

### Grafana Security
```
GF_AUTH_ANONYMOUS_ENABLED=false      # Disable anonymous access
GF_SECURITY_ADMIN_USER=admin         # Admin username
GF_SECURITY_ADMIN_PASSWORD=admin     # Admin password (change in production!)
```

**Production Recommendation:**
```yaml
environment:
  - GF_SECURITY_ADMIN_PASSWORD__FILE=/run/secrets/admin_password
secrets:
  admin_password:
    file: ./secrets/grafana_admin.bcrypt
```

## Testing Checklist

- [ ] All containers start successfully: `docker compose ps`
- [ ] All services healthy: `docker compose ps` (all "Up")
- [ ] Grafana accessible: http://localhost:3000
- [ ] Prometheus accessible: http://localhost:9090
- [ ] Alertmanager accessible: http://localhost:9093
- [ ] Prometheus targets up: http://localhost:9090/targets
- [ ] Alert rules loaded: http://localhost:9090/rules
- [ ] Grafana datasources connected: Grafana → Configuration → Data Sources
- [ ] Dashboard visible: Grafana → Dashboards → Network Management
- [ ] Metrics flowing: Check dashboard panels for data
- [ ] Alerts can fire: Trigger CPU load, check http://localhost:9090/alerts

## Verification Commands

```bash
# Check all services running
docker compose ps

# View service logs
docker logs prometheus
docker logs alertmanager
docker logs grafana

# Verify Prometheus targets
curl -s http://localhost:9090/api/v1/targets | jq '.data.activeTargets[] | {job: .labels.job, health: .health}'

# Verify alert rules loaded
curl -s http://localhost:9090/api/v1/rules | jq '.data.groups[].rules[] | {alert: .name, state: .state}'

# Check Alertmanager status
curl -s http://localhost:9093/api/v1/status | jq

# Validate alert rules syntax
docker exec prometheus promtool check rules /etc/prometheus/alerts.yml

# Trigger test alert (generate CPU load)
docker exec node-exporter sh -c "dd if=/dev/zero of=/dev/null &"
# Stop after test:
docker exec node-exporter pkill dd
```
