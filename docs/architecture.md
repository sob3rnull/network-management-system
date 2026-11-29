# Architecture

Reviewed 29 November 2026 at `9ef55733efa6`.

A Docker Compose monitoring lab combining metrics, logs, dashboards and alert routing to illustrate network-management concepts.

## Component and data flow

```mermaid
flowchart LR
  E["Exporters"] --> P["Prometheus"] --> A["Alertmanager"]
  S["Syslog-ng"] --> T["Promtail"] --> L["Loki"]
  P --> G["Grafana"]
  L --> G
```

- [docker-compose.yml](../docker-compose.yml) — Service topology and mounts.
- [prometheus/config/prometheus.yml](../prometheus/config/prometheus.yml) — Scrape jobs and rule loading.
- [prometheus/config/alerts.yml](../prometheus/config/alerts.yml) — Alert definitions.
- [alertmanager/config/alertmanager.yml](../alertmanager/config/alertmanager.yml) — Routing configuration.
- [promtail/config/promtail-config.yml](../promtail/config/promtail-config.yml) — Log shipping.
- [grafana/config/provisioning](../grafana/config/provisioning) — Dashboard and data-source provisioning.
- [validate.sh](../validate.sh) — Static validation script.

## Runtime and dependencies

Docker Compose, Prometheus, Grafana, Alertmanager, Loki, Promtail, syslog-ng, node-exporter, cAdvisor, SNMP exporter.

Linux host mounts are used by exporters; Docker Desktop does not imply monitoring the Windows host itself. Existing images use latest tags, so a historical working deployment is not a reproducible version lock.

## Boundaries and limitations

- SNMP exporter is defined, but the inspected Prometheus scrape config has no SNMP target job.
- Comments comparing Alertmanager to SNMP traps are analogies; Alertmanager is not an SNMP trap receiver here.
- The repository tracks a Grafana database, logs and downloaded plugins.
- Two top-level license files exist and need owner reconciliation; neither was changed.

See [security](security.md) for trust boundaries and [design decisions](design-decisions.md) for trade-offs.
