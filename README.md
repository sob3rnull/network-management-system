# Network management and observability lab

A Docker Compose monitoring lab combining metrics, logs, dashboards and alert routing to illustrate network-management concepts.

**Status:** Completed academic project. Source reviewed on 29 November 2026 at `9ef55733efa6`. This status does not imply production readiness.

[Architecture](docs/architecture.md) · [Development log](docs/development-log.md) · [Design decisions](docs/design-decisions.md) · [Security](docs/security.md) · [Earlier project reference](docs/project-reference.md)

## What is implemented

| Location | Responsibility |
|---|---|
| [docker-compose.yml](docker-compose.yml) | Service topology and mounts |
| [prometheus/config/prometheus.yml](prometheus/config/prometheus.yml) | Scrape jobs and rule loading |
| [prometheus/config/alerts.yml](prometheus/config/alerts.yml) | Alert definitions |
| [alertmanager/config/alertmanager.yml](alertmanager/config/alertmanager.yml) | Routing configuration |
| [promtail/config/promtail-config.yml](promtail/config/promtail-config.yml) | Log shipping |
| [grafana/config/provisioning](grafana/config/provisioning) | Dashboard and data-source provisioning |
| [validate.sh](validate.sh) | Static validation script |

**Stack:** Docker Compose, Prometheus, Grafana, Alertmanager, Loki, Promtail, syslog-ng, node-exporter, cAdvisor, SNMP exporter.

## Setup and run

Commands below start in the repository root unless an explicit directory change is shown.

Linux host mounts are used by exporters; Docker Desktop does not imply monitoring the Windows host itself. Existing images use latest tags, so a historical working deployment is not a reproducible version lock.

```powershell
docker compose config --quiet
# Use an isolated Linux-compatible Docker environment after reviewing settings.
# Start only after replacing demo credentials and reviewing published ports.
docker compose up -d
```

## Verification

validate.sh is present, but set -e with ((PASSED++)) can terminate on the first increment. It also references the missing README_NETWORK_MANAGEMENT.md. Do not treat it as a passing suite.

Audit run: docker compose config --quiet passed with an obsolete version-field warning. No containers, SNMP devices or alert delivery checks were started.

## Known limitations

- SNMP exporter is defined, but the inspected Prometheus scrape config has no SNMP target job.
- Comments comparing Alertmanager to SNMP traps are analogies; Alertmanager is not an SNMP trap receiver here.
- The repository tracks a Grafana database, logs and downloaded plugins.
- Two top-level license files exist and need owner reconciliation; neither was changed.

## Proposed next step

Fix validation, pin compatible images, use clean runtime volumes and add a real SNMP scrape target only if required by the project.

## License

Existing notices: [LICENSE](LICENSE), [LICENSE.md](LICENSE.md). No license was changed. If notices conflict, clarify them with the owners before redistribution.
