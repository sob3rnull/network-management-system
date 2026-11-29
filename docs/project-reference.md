# Earlier project reference

Preserved from the README at `9ef55733efa6c4cc071a66205ebbd0b7f18d3dcc`. This is historical reference material, not the current setup or verification record. Statements about live deployment, test counts, completed integrations and future features may be stale. Use the [current README](../README.md) and reviewed documents for current source-backed status. Credential examples and private addresses have been omitted.

# Cloud-Native Network Management System

## Architecture Overview

This project implements a **cloud-native network management system** that maps traditional SNMP-based Network Management System (NMS) architecture to modern observability tools. The system demonstrates academic network management principles as described in Subramanian (2010) and Verma (2009), using Docker-orchestrated monitoring infrastructure.

## Traditional NMS to Modern Stack Mapping

| Traditional Component | Modern Implementation | Function | Port |
|----------------------|----------------------|----------|------|
| **NMS Manager / SNMP Poller** | Prometheus | Polls agents, evaluates thresholds, stores time-series metrics | 9090 |
| **SNMP Agents (MIB-II, HOST-RESOURCES-MIB)** | Node Exporter | Exposes host-level metrics (CPU, memory, disk, network) | 9100 |
| **SNMP Agents (Custom Enterprise MIB)** | cAdvisor | Exposes container infrastructure metrics | 8080 |
| **SNMP Trap Receiver (RFC 1215)** | Alertmanager | Receives and routes alerts based on severity | 9093 |
| **Syslog Server / Event Log** | Loki | Aggregates and stores log data | 3100 |
| **Log Forwarder** | Promtail | Collects and ships logs to Loki | 1514, 9080 |
| **Management Console GUI** | Grafana | Visualizes metrics and logs, dashboards | 3000 |
| **SNMP Gateway** | SNMP Exporter | Polls legacy SNMP devices | 9116 |
| **Syslog Forwarder** | Syslog-ng | Legacy syslog integration | 514 (UDP), 601 (TCP) |

### Key Architectural Concepts

#### 1. **Management Network (Out-of-Band)**
All services communicate over a dedicated Docker bridge network called `monitoring`, simulating an **out-of-band management VLAN** used in production networks to isolate management traffic from data plane traffic.

#### 2. **Managed Objects**
Prometheus metrics exposed by exporters map to **SNMP Managed Objects** (MIB variables):
- `node_cpu_seconds_total` → `hrProcessorLoad` (HOST-RESOURCES-MIB)
- `node_memory_MemAvailable_bytes` → `hrStorageUsed` (HOST-RESOURCES-MIB)
- `node_network_receive_bytes_total` → `ifInOctets` (IF-MIB, RFC 2863)
- `node_filesystem_avail_bytes` → `hrStorageAllocationUnits` (HOST-RESOURCES-MIB)

#### 3. **SNMP Traps → Prometheus Alerts**
Alert rules in `prometheus/config/alerts.yml` simulate SNMP trap generation:
- **linkDown trap** → `NodeDown` alert (target unreachable)
- **RMON risingAlarm** → `HighCPUUsage`, `HighMemoryUsage` alerts
- **Authentication failure** → Security alerts
- **Custom enterprise traps** → Service-specific alerts

#### 4. **Severity-Based Routing**
Alertmanager implements **trap severity filtering** similar to SNMP trap handlers:
- **Critical** (severity 1) → Immediate notification, no grouping
- **Warning** (severity 4) → Grouped notifications
- **Info** (severity 6) → Aggregated, low-priority notifications

---

## FCAPS Framework Implementation

This system demonstrates **four of the five FCAPS domains** for network management:

### 1. **Fault Management** ✓
- **Threshold-based monitoring**: Prometheus alert rules detect threshold violations
- **Automatic fault detection**: `NodeDown`, `HighCPUUsage`, `PacketErrorRate` alerts
- **Trap generation simulation**: Alerts sent to Alertmanager (trap receiver)
- **Event correlation**: Alertmanager inhibition rules prevent alert storms
- **Root cause analysis**: Alert annotations provide diagnostic context

**Implementation:**
- Alert rules: `prometheus/config/alerts.yml`
- 14 predefined fault detection rules
- Simulates SNMP traps: linkDown, risingAlarm, authenticationFailure

### 2. **Performance Management** ✓
- **Baseline establishment**: Rolling averages using `avg_over_time()`
- **Trend analysis**: Linear regression forecasting with `predict_linear()`
- **Threshold monitoring**: PromQL expressions evaluate performance boundaries
- **Capacity planning**: 7-day and 30-day disk usage forecasts
- **QoS measurement**: 95th percentile network throughput analysis

**Implementation:**
- Dashboard: `grafana/config/provisioning/dashboards/files/network_management_dashboard.json`
- Demonstrates: rolling averages, percentiles, linear regression
- Simulates: RMON statistics groups, Interface performance counters

### 3. **Configuration Management** ✓
- **Version-controlled infrastructure**: All configurations in Git
- **Declarative configuration**: Docker Compose for orchestration
- **Automated provisioning**: Grafana datasources and dashboards provisioned as code
- **Change tracking**: Git history provides audit trail
- **Reproducibility**: Entire stack deployable with single command

**Implementation:**
- Infrastructure as Code: `docker-compose.yml`
- Grafana provisioning: `grafana/config/provisioning/`
- Prometheus config: `prometheus/config/prometheus.yml`
- Alert rules: `prometheus/config/alerts.yml`

### 4. **Security Management** ✓
- **Authentication**: Grafana enforces user authentication (no anonymous access)
- **Access control**: Environment-variable based credential management
- **Audit capability**: All configuration changes tracked in Git
- **Secure defaults**: Anonymous access disabled, authentication required
- **Management plane protection**: Dedicated monitoring network isolation

**Implementation:**
- Grafana security: `GF_AUTH_ANONYMOUS_ENABLED=false`
- Admin credentials: `GF_SECURITY_ADMIN_USER`, `GF_SECURITY_ADMIN_PASSWORD`
- Network isolation: Dedicated `monitoring` Docker network
- Future enhancement: TLS certificates, bcrypt password hashing, RBAC

### 5. **Accounting Management** (Future Work)
- Not currently implemented
- Could be added via: Resource usage tracking, billing integration, quota management

---

## Alert Rules and SNMP Trap Simulation

The following alert rules simulate traditional SNMP traps and RMON alarms:

| Alert Name | SNMP Equivalent | Severity | Description |
|-----------|----------------|----------|-------------|
| `NodeDown` | linkDown (RFC 1215, trap 2) | Critical | Target unreachable, simulates ifOperStatus = down(2) |
| `HighCPUUsage` | RMON risingAlarm | Warning | CPU usage > 80% for 5 minutes |
| `CriticalCPUUsage` | Enterprise critical trap | Critical | CPU usage > 95% for 2 minutes |
| `HighMemoryUsage` | RMON risingAlarm | Warning | Memory usage > 85% |
| `DiskSpaceLow` | Storage threshold | Warning | Disk free space < 20% |
| `DiskSpaceCritical` | Critical storage trap | Critical | Disk free space < 10% |
| `HighNetworkReceive` | ifInOctets risingAlarm | Warning | RX traffic > 100 MBps |
| `HighNetworkTransmit` | ifOutOctets risingAlarm | Warning | TX traffic > 100 MBps |
| `PacketErrorRate` | ifInErrors + ifOutErrors | Warning | Packet errors > 10/sec |
| `ContainerRestartRate` | Service instability | Warning | Frequent container restarts |
| `FilesystemInodeUsageHigh` | Inode threshold | Warning | Inode usage > 80% |
| `PrometheusTargetDown` | SNMP agent unreachable | Critical | Scrape target unavailable |
| `LogErrorBurst` | Syslog error burst | Warning | Error log rate > 10/sec |
| `PrometheusConfigReloadFailed` | Configuration error | Critical | Config reload failed |
| `GrafanaServiceDown` | Management console down | Critical | Grafana unreachable |

---

## Performance Management Techniques

### 1. Rolling Average Monitoring
**PromQL Implementation:**
```promql
avg_over_time((100 - (avg by (instance) (irate(node_cpu_seconds_total{mode="idle"}[5m])) * 100))[15m:1m])
```
**Purpose:** Smooths noisy metrics, identifies sustained trends vs transient spikes

**Use Case:** Distinguish between temporary CPU bursts and sustained high load

---

### 2. Linear Regression Forecasting
**PromQL Implementation:**
```promql
predict_linear(node_filesystem_avail_bytes{fstype!~"tmpfs"}[6h], 7*24*3600)
```
**Purpose:** Predicts future resource exhaustion based on historical growth rate

**Use Case:** Capacity planning—estimate when disk will be full (7 days, 30 days)

---

### 3. 95th Percentile Throughput
**PromQL Implementation:**
```promql
quantile_over_time(0.95, rate(node_network_receive_bytes_total[5m])[1h:])
```
**Purpose:** Represents typical "peak" performance, filters outliers

**Use Case:** QoS validation, SLA measurement (95% of traffic below committed rate)

---

## Directory Structure

```
enter-the-metrics/
├── docker-compose.yml                  # Orchestration configuration
├── README.md                           # This file
│
├── prometheus/
│   └── config/
│       ├── prometheus.yml              # Scrape configs, alertmanager integration
│       └── alerts.yml                  # Alert rules (14 rules)
│
├── alertmanager/
│   └── config/
│       └── alertmanager.yml            # Severity-based routing, inhibition rules
│
├── grafana/
│   ├── data/                           # Persistent Grafana data
│   ├── logs/                           # Grafana logs
│   └── config/
│       └── provisioning/
│           ├── datasources/
│           │   ├── prometheus.yml      # Prometheus datasource
│           │   └── loki.yml            # Loki datasource
│           └── dashboards/
│               ├── network_management.yml  # Dashboard provisioning config
│               └── files/
│                   └── network_management_dashboard.json  # Main dashboard
│
├── loki/
│   └── config/
│       └── loki-config.yml             # Log storage configuration
│
├── promtail/
│   └── config/
│       └── promtail-config.yml         # Log collection configuration
│
├── syslog-ng/
│   └── config/
│       └── syslog-ng.conf              # Syslog forwarding configuration
│
└── snmp-exporter/
    └── config/
        └── snmp.yml                    # SNMP community and module configuration
```

---

## Quick Start

### Prerequisites
- Docker Engine 20.10+
- Docker Compose 1.29+

### Deployment

1. **Clone the repository:**
```bash
git clone https://github.com/ssanj/enter-the-metrics.git
cd enter-the-metrics
```

2. **Start the stack:**
```bash
docker compose up -d
```

3. **Verify all services are running:**
```bash
docker compose ps
```

4. **Access the management console:**
- **Grafana UI**: http://localhost:3000
  - Username: `admin`
[Credential example omitted; use your private configuration.]
- **Prometheus UI**: http://localhost:9090
- **Alertmanager UI**: http://localhost:9093

5. **View the Network Management Dashboard:**
   - Navigate to **Dashboards → Network Management → Network Management System - Performance & Fault Monitoring**

---

## Service Endpoints

| Service | Web UI | Metrics | Other Ports |
|---------|--------|---------|-------------|
| Grafana | [http://localhost:3000](http://localhost:3000) | [/metrics](http://localhost:3000/metrics) | - |
| Prometheus | [http://localhost:9090](http://localhost:9090) | [/metrics](http://localhost:9090/metrics) | - |
| Alertmanager | [http://localhost:9093](http://localhost:9093) | [/metrics](http://localhost:9093/metrics) | - |
| Loki | [http://localhost:3100/ready](http://localhost:3100/ready) | [/metrics](http://localhost:3100/metrics) | - |
| Promtail | [http://localhost:9080](http://localhost:9080) | [/metrics](http://localhost:9080/metrics) | TCP 1514 |
| Node Exporter | [http://localhost:9100](http://localhost:9100) | [/metrics](http://localhost:9100/metrics) | - |
| cAdvisor | [http://localhost:8080](http://localhost:8080) | [/metrics](http://localhost:8080/metrics) | - |
| SNMP Exporter | [http://localhost:9116](http://localhost:9116) | [/metrics](http://localhost:9116/metrics) | - |
| Syslog-ng | - | - | UDP 514, TCP 601 |

---

## Testing Alerts

### Trigger CPU Alert
```bash
# Generate CPU load
docker exec -it node-exporter dd if=/dev/zero of=/dev/null &
# Stop after testing:
docker exec -it node-exporter pkill dd
```

### View Active Alerts
- **Prometheus**: http://localhost:9090/alerts
- **Alertmanager**: http://localhost:9093/#/alerts

### Silence Alerts (Testing)
Use Alertmanager UI to create silences for maintenance windows

---

## Monitoring External Devices

### Adding SNMP-Enabled Devices

1. **Configure SNMP community in device** (e.g., router, switch)

2. **Update `snmp-exporter/config/snmp.yml`:**
```yaml
auth:
  community: your_snmp_community
```

3. **Add scrape job to `prometheus/config/prometheus.yml`:**
```yaml
- job_name: 'network-device'
  static_configs:
  - targets: ['LAB_ADDRESS']  # Device IP
    labels:
      device_name: 'core-switch-01'
  metrics_path: /snmp
  params:
    module: [if_mib]
  relabel_configs:
    - source_labels: [__address__]
      target_label: __param_target
    - source_labels: [__param_target]
      target_label: instance
    - target_label: __address__
      replacement: snmp-exporter:9116
```

4. **Reload Prometheus configuration:**
```bash
docker exec prometheus kill -HUP 1
# Or use API:
curl -X POST http://localhost:9090/-/reload
```

---

## Security Hardening (Production)

### Current Security Features
- ✓ Grafana authentication enforced
- ✓ Anonymous access disabled
- ✓ Isolated management network
- ✓ Configuration as code (audit trail)

### Recommended Enhancements

1. **TLS/HTTPS Encryption:**
   - Deploy Nginx reverse proxy with Let's Encrypt certificates
   - Encrypt all management traffic

2. **Strong Authentication:**
```yaml
# Use bcrypt-hashed password in docker-compose.yml:
environment:
  - GF_SECURITY_ADMIN_PASSWORD__FILE=/run/secrets/grafana_admin_password
secrets:
[Credential example omitted; use your private configuration.]
```

3. **Role-Based Access Control (RBAC):**
   - Configure Grafana teams and permissions
   - Implement OAuth2/LDAP integration

4. **Network Segmentation:**
   - Use Docker networks with firewall rules
   - Restrict service-to-service communication

5. **Secret Management:**
   - Store credentials in Docker secrets or HashiCorp Vault
   - Never commit secrets to Git

---

## Troubleshooting

### Grafana Permission Errors
If Grafana fails with permission errors:
```bash
sudo chown -R 472:0 ./grafana/data
```

### Alert Rules Not Loading
Check Prometheus logs:
```bash
docker logs prometheus
```
Validate alert syntax:
```bash
promtool check rules prometheus/config/alerts.yml
```

### Alertmanager Not Receiving Alerts
Verify Alertmanager is reachable from Prometheus:
```bash
docker exec prometheus wget -qO- http://alertmanager:9093/-/healthy
```

### Dashboard Not Appearing
Check provisioning logs:
```bash
docker logs grafana | grep -i provision
```

---

## Academic References

This implementation is based on network management principles from:

1. **Subramanian, M. (2010).** *Network Management: Principles and Practice* (2nd ed.). Pearson Education.
   - FCAPS framework
   - SNMP architecture and MIB design
   - Fault and performance management techniques

2. **Verma, P. (2009).** *SNMP and Network Management* (2nd ed.). Prentice Hall.
   - SNMP protocol details (v1, v2c, v3)
   - Trap generation and handling
   - RMON and threshold-based monitoring

3. **RFC 1215** - Convention for defining traps for use with SNMP
4. **RFC 2819** - Remote Network Monitoring Management Information Base (RMON)
5. **RFC 2863** - The Interfaces Group MIB (IF-MIB)
6. **RFC 3410-3418** - SNMP Version 3 specifications

---

## Future Enhancements

- [ ] Implement Accounting Management (FCAPS domain 5)
- [ ] Add SNMP v3 support with authentication and encryption
- [ ] Integrate with ticketing system (e.g., Jira) for alert workflows
- [ ] Implement anomaly detection with machine learning
- [ ] Add distributed tracing with Jaeger/Tempo
- [ ] Create Ansible playbooks for automated deployment
- [ ] Implement high-availability Prometheus with federation
- [ ] Add long-term storage with Thanos or Cortex

---

## Contributing

Contributions are welcome! Areas for improvement:
- Additional alert rules for specific use cases
- More comprehensive dashboards
- Integration with external notification systems
- Documentation improvements

---

## License

[Include original license information]

---

## Acknowledgments

- Original project: [grafana-loki-syslog-aio](https://github.com/lux4rd0/grafana-loki-syslog-aio)
- Prometheus community for excellent documentation
- Grafana Labs for visualization tools

---

**Author:** [Original Author] + Network Management Architecture by [Your Name]
**Last Updated:** March 2026
