#!/bin/bash

# Network Management System - Configuration Validation Script
# This script validates all configuration files before deployment

set -e

echo "=================================================="
echo "Network Management System - Configuration Validator"
echo "=================================================="
echo ""

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Counters
PASSED=0
FAILED=0
WARNINGS=0

# Check function
check() {
    local description="$1"
    local command="$2"
    
    echo -n "Checking: $description... "
    
    if eval "$command" > /dev/null 2>&1; then
        echo -e "${GREEN}✓ PASS${NC}"
        ((PASSED++))
        return 0
    else
        echo -e "${RED}✗ FAIL${NC}"
        ((FAILED++))
        return 1
    fi
}

# Warning function
warn() {
    local message="$1"
    echo -e "${YELLOW}⚠ WARNING: $message${NC}"
    ((WARNINGS++))
}

echo "=== File Existence Checks ==="
echo ""

check "Docker Compose file exists" "test -f docker-compose.yml"
check "Prometheus config exists" "test -f prometheus/config/prometheus.yml"
check "Alert rules exist" "test -f prometheus/config/alerts.yml"
check "Alertmanager config exists" "test -f alertmanager/config/alertmanager.yml"
check "Grafana datasource (Prometheus) exists" "test -f grafana/config/provisioning/datasources/prometheus.yml"
check "Grafana datasource (Loki) exists" "test -f grafana/config/provisioning/datasources/loki.yml"
check "Network Management dashboard exists" "test -f grafana/config/provisioning/dashboards/files/network_management_dashboard.json"
check "Dashboard provisioning config exists" "test -f grafana/config/provisioning/dashboards/network_management.yml"

echo ""
echo "=== Docker Compose Validation ==="
echo ""

check "Docker Compose syntax valid" "docker compose config > /dev/null"
check "Monitoring network defined" "grep -q 'monitoring:' docker-compose.yml"
check "Grafana service defined" "grep -q 'grafana:' docker-compose.yml"
check "Prometheus service defined" "grep -q 'prometheus:' docker-compose.yml"
check "Alertmanager service defined" "grep -q 'alertmanager:' docker-compose.yml"
check "Node Exporter service defined" "grep -q 'node-exporter:' docker-compose.yml"
check "cAdvisor service defined" "grep -q 'cadvisor:' docker-compose.yml"
check "Loki service defined" "grep -q 'loki:' docker-compose.yml"
check "Promtail service defined" "grep -q 'promtail:' docker-compose.yml"

echo ""
echo "=== Prometheus Configuration Validation ==="
echo ""

check "Prometheus scrape config for node-exporter" "grep -q 'local-node-exporter' prometheus/config/prometheus.yml"
check "Prometheus scrape config for cadvisor" "grep -q 'caadvisor' prometheus/config/prometheus.yml"
check "Prometheus scrape config for grafana" "grep -q 'grafana' prometheus/config/prometheus.yml"
check "Alertmanager target configured" "grep -q 'alertmanager:9093' prometheus/config/prometheus.yml"
check "Alert rules file referenced" "grep -q 'alerts.yml' prometheus/config/prometheus.yml"

echo ""
echo "=== Alert Rules Validation ==="
echo ""

# Count alert rules
ALERT_COUNT=$(grep -c "^      - alert:" prometheus/config/alerts.yml || echo "0")
echo "  Found $ALERT_COUNT alert rules"

if [ "$ALERT_COUNT" -ge 10 ]; then
    echo -e "${GREEN}✓ PASS${NC} - Sufficient alert rules defined (≥10)"
    ((PASSED++))
else
    echo -e "${RED}✗ FAIL${NC} - Insufficient alert rules (<10)"
    ((FAILED++))
fi

check "NodeDown alert defined" "grep -q 'alert: NodeDown' prometheus/config/alerts.yml"
check "HighCPUUsage alert defined" "grep -q 'alert: HighCPUUsage' prometheus/config/alerts.yml"
check "HighMemoryUsage alert defined" "grep -q 'alert: HighMemoryUsage' prometheus/config/alerts.yml"
check "DiskSpaceLow alert defined" "grep -q 'alert: DiskSpaceLow' prometheus/config/alerts.yml"
check "Critical severity alerts exist" "grep -q 'severity: critical' prometheus/config/alerts.yml"
check "Warning severity alerts exist" "grep -q 'severity: warning' prometheus/config/alerts.yml"

echo ""
echo "=== Alertmanager Configuration Validation ==="
echo ""

check "Alertmanager route configuration" "grep -q 'route:' alertmanager/config/alertmanager.yml"
check "Critical severity route defined" "grep -q 'severity: critical' alertmanager/config/alertmanager.yml"
check "Warning severity route defined" "grep -q 'severity: warning' alertmanager/config/alertmanager.yml"
check "Info severity route defined" "grep -q 'severity: info' alertmanager/config/alertmanager.yml"
check "Inhibition rules defined" "grep -q 'inhibit_rules:' alertmanager/config/alertmanager.yml"
check "Receivers defined" "grep -q 'receivers:' alertmanager/config/alertmanager.yml"

echo ""
echo "=== Grafana Configuration Validation ==="
echo ""

check "Grafana authentication disabled for anonymous" "grep -q 'GF_AUTH_ANONYMOUS_ENABLED=false' docker-compose.yml"
check "Prometheus datasource URL correct" "grep -q 'prometheus:9090' grafana/config/provisioning/datasources/prometheus.yml"
check "Loki datasource configured" "grep -q 'loki' grafana/config/provisioning/datasources/loki.yml"
check "Dashboard JSON is valid JSON" "python3 -m json.tool grafana/config/provisioning/dashboards/files/network_management_dashboard.json > /dev/null"

echo ""
echo "=== Network Architecture Validation ==="
echo ""

# Count services using monitoring network
MONITORING_NETWORK_COUNT=$(grep -c "monitoring: null" docker-compose.yml || echo "0")
echo "  Found $MONITORING_NETWORK_COUNT services on monitoring network"

if [ "$MONITORING_NETWORK_COUNT" -ge 7 ]; then
    echo -e "${GREEN}✓ PASS${NC} - All major services on monitoring network"
    ((PASSED++))
else
    echo -e "${YELLOW}⚠ WARNING${NC} - Not all services on monitoring network (found: $MONITORING_NETWORK_COUNT)"
    ((WARNINGS++))
fi

echo ""
echo "=== Documentation Validation ==="
echo ""

check "Network management README exists" "test -f README_NETWORK_MANAGEMENT.md"
check "Project structure doc exists" "test -f PROJECT_STRUCTURE.md"
check "FCAPS mentioned in documentation" "grep -q 'FCAPS' README_NETWORK_MANAGEMENT.md"
check "Architecture mapping table present" "grep -q 'Traditional Component.*Modern Implementation' README_NETWORK_MANAGEMENT.md"
check "Alert rules documented" "grep -q 'NodeDown' README_NETWORK_MANAGEMENT.md"

echo ""
echo "=== Security Configuration Validation ==="
echo ""

if grep -q "GF_SECURITY_ADMIN_PASSWORD=admin" docker-compose.yml; then
    warn "Default Grafana password detected - change in production!"
fi

if grep -q "http://" grafana/config/provisioning/datasources/prometheus.yml; then
    warn "Datasources using HTTP - consider TLS for production"
fi

echo ""
echo "=================================================="
echo "Validation Summary"
echo "=================================================="
echo -e "${GREEN}Passed: $PASSED${NC}"
echo -e "${RED}Failed: $FAILED${NC}"
echo -e "${YELLOW}Warnings: $WARNINGS${NC}"
echo ""

if [ "$FAILED" -eq 0 ]; then
    echo -e "${GREEN}✓ All critical checks passed!${NC}"
    echo ""
    echo "You can now start the stack with:"
    echo "  docker compose up -d"
    echo ""
    echo "Access points:"
    echo "  - Grafana:       http://localhost:3000 (admin/admin)"
    echo "  - Prometheus:    http://localhost:9090"
    echo "  - Alertmanager:  http://localhost:9093"
    exit 0
else
    echo -e "${RED}✗ Some checks failed. Please fix the issues above.${NC}"
    exit 1
fi
