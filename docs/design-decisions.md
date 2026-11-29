# Design decisions

## Evidence and interpretation

Observed design composes established tools to teach separate metric and log pipelines. Retrospective trade-off: more realistic integration work but a larger resource footprint and more configuration drift than a single process.

## Source anchors

- [docker-compose.yml](../docker-compose.yml) — Service topology and mounts.
- [prometheus/config/prometheus.yml](../prometheus/config/prometheus.yml) — Scrape jobs and rule loading.
- [prometheus/config/alerts.yml](../prometheus/config/alerts.yml) — Alert definitions.
- [alertmanager/config/alertmanager.yml](../alertmanager/config/alertmanager.yml) — Routing configuration.
- [promtail/config/promtail-config.yml](../promtail/config/promtail-config.yml) — Log shipping.
- [grafana/config/provisioning](../grafana/config/provisioning) — Dashboard and data-source provisioning.
- [validate.sh](../validate.sh) — Static validation script.

## Trade-offs visible in the implementation

- SNMP exporter is defined, but the inspected Prometheus scrape config has no SNMP target job.
- Comments comparing Alertmanager to SNMP traps are analogies; Alertmanager is not an SNMP trap receiver here.
- The repository tracks a Grafana database, logs and downloaded plugins.
- Two top-level license files exist and need owner reconciliation; neither was changed.

## Proposed improvement

Fix validation, pin compatible images, use clean runtime volumes and add a real SNMP scrape target only if required by the project.

This proposal is retrospective reviewer analysis, not an accepted roadmap or an implemented feature. No record proving a comparison with unspecified alternative technologies was found in the reviewed material. Existing project guides remain the source for any explicitly documented original rationale.
