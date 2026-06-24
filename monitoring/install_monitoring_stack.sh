#!/usr/bin/env bash
set -Eeuo pipefail

MONITORING_IP="${1:-}"
ADMIN_IP="${2:-}"

if [[ -z "$MONITORING_IP" || -z "$ADMIN_IP" ]]; then
  echo "Usage: sudo bash install_monitoring_stack.sh MONITORING_PUBLIC_IP ADMIN_PUBLIC_IP"
  echo "Example: sudo bash install_monitoring_stack.sh 1.2.3.4 5.6.7.8"
  exit 1
fi

if [[ $EUID -ne 0 ]]; then
  echo "Run as root/sudo"
  exit 1
fi

BASE="/opt/neoproxy-monitoring"
GRAFANA_PASS="CHANGE_ME_NeoProxy_2026!"

SG_IP="143.198.80.107"
INDO_IPS=(
  "116.206.196.222"
  "116.206.196.224"
  "116.206.196.229"
  "116.206.196.230"
  "116.206.196.231"
  "116.206.196.233"
  "116.206.196.234"
  "116.206.196.235"
)

apt-get update
apt-get install -y ca-certificates curl gnupg ufw jq

if ! command -v docker >/dev/null 2>&1; then
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  chmod a+r /etc/apt/keyrings/docker.gpg
  . /etc/os-release
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu ${VERSION_CODENAME} stable" > /etc/apt/sources.list.d/docker.list
  apt-get update
  apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
fi

mkdir -p "$BASE"/{prometheus,grafana,loki,alertmanager}

cat > "$BASE/docker-compose.yml" <<YAML
services:
  prometheus:
    image: prom/prometheus:latest
    container_name: neoproxy-prometheus
    restart: unless-stopped
    command:
      - "--config.file=/etc/prometheus/prometheus.yml"
      - "--storage.tsdb.retention.time=30d"
      - "--web.enable-lifecycle"
    ports:
      - "9090:9090"
    volumes:
      - ./prometheus/prometheus.yml:/etc/prometheus/prometheus.yml:ro
      - ./prometheus/rules.yml:/etc/prometheus/rules.yml:ro
      - prometheus_data:/prometheus
    networks:
      - monitoring

  alertmanager:
    image: prom/alertmanager:latest
    container_name: neoproxy-alertmanager
    restart: unless-stopped
    command:
      - "--config.file=/etc/alertmanager/alertmanager.yml"
    ports:
      - "9093:9093"
    volumes:
      - ./alertmanager/alertmanager.yml:/etc/alertmanager/alertmanager.yml:ro
    networks:
      - monitoring

  loki:
    image: grafana/loki:latest
    container_name: neoproxy-loki
    restart: unless-stopped
    command: -config.file=/etc/loki/local-config.yaml
    ports:
      - "3100:3100"
    volumes:
      - ./loki/loki-config.yml:/etc/loki/local-config.yaml:ro
      - loki_data:/loki
    networks:
      - monitoring

  grafana:
    image: grafana/grafana:latest
    container_name: neoproxy-grafana
    restart: unless-stopped
    ports:
      - "3000:3000"
    environment:
      GF_SECURITY_ADMIN_USER: admin
      GF_SECURITY_ADMIN_PASSWORD: "${GRAFANA_PASS}"
      GF_USERS_ALLOW_SIGN_UP: "false"
    volumes:
      - grafana_data:/var/lib/grafana
      - ./grafana/provisioning:/etc/grafana/provisioning
    depends_on:
      - prometheus
      - loki
    networks:
      - monitoring

networks:
  monitoring:

volumes:
  prometheus_data:
  grafana_data:
  loki_data:
YAML

cat > "$BASE/prometheus/prometheus.yml" <<YAML
global:
  scrape_interval: 15s
  evaluation_interval: 15s

rule_files:
  - /etc/prometheus/rules.yml

alerting:
  alertmanagers:
    - static_configs:
        - targets:
            - alertmanager:9093

scrape_configs:
  - job_name: "proxy-nodes"
    static_configs:
      - targets:
          - "${SG_IP}:9100"
        labels:
          instance: "sg-proxy"
          country: "singapore"
          role: "front-proxy"

      - targets:
          - "116.206.196.222:9100"
        labels:
          instance: "id-exit-1"
          country: "indonesia"
          role: "exit-proxy"
          exit: "indo1"

      - targets:
          - "116.206.196.224:9100"
        labels:
          instance: "id-exit-2"
          country: "indonesia"
          role: "exit-proxy"
          exit: "indo2"

      - targets:
          - "116.206.196.229:9100"
        labels:
          instance: "id-exit-3"
          country: "indonesia"
          role: "exit-proxy"
          exit: "indo3"

      - targets:
          - "116.206.196.230:9100"
        labels:
          instance: "id-exit-4"
          country: "indonesia"
          role: "exit-proxy"
          exit: "indo4"

      - targets:
          - "116.206.196.231:9100"
        labels:
          instance: "id-exit-5"
          country: "indonesia"
          role: "exit-proxy"
          exit: "indo5"

      - targets:
          - "116.206.196.233:9100"
        labels:
          instance: "id-exit-6"
          country: "indonesia"
          role: "exit-proxy"
          exit: "indo6"

      - targets:
          - "116.206.196.234:9100"
        labels:
          instance: "id-exit-7"
          country: "indonesia"
          role: "exit-proxy"
          exit: "indo7"

      - targets:
          - "116.206.196.235:9100"
        labels:
          instance: "id-exit-8"
          country: "indonesia"
          role: "exit-proxy"
          exit: "indo8"
YAML

cat > "$BASE/prometheus/rules.yml" <<'YAML'
groups:
  - name: neoproxy-vps-alerts
    rules:
      - alert: VPSDown
        expr: up == 0
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "VPS down: {{ $labels.instance }}"
          description: "{{ $labels.instance }} tidak bisa di-scrape Prometheus lebih dari 1 menit."

      - alert: HighCPUUsage
        expr: 100 - (avg by(instance) (rate(node_cpu_seconds_total{mode="idle"}[2m])) * 100) > 80
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "CPU tinggi: {{ $labels.instance }}"
          description: "CPU usage di {{ $labels.instance }} lebih dari 80% selama 5 menit."

      - alert: HighRAMUsage
        expr: (1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100 > 85
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "RAM tinggi: {{ $labels.instance }}"
          description: "RAM usage di {{ $labels.instance }} lebih dari 85% selama 5 menit."

      - alert: DiskAlmostFull
        expr: (1 - (node_filesystem_avail_bytes{fstype!~"tmpfs|overlay"} / node_filesystem_size_bytes{fstype!~"tmpfs|overlay"})) * 100 > 85
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "Disk hampir penuh: {{ $labels.instance }}"
          description: "Disk usage di {{ $labels.instance }} lebih dari 85%."

      - alert: HighNetworkReceiveMbps
        expr: rate(node_network_receive_bytes_total{device!~"lo"}[2m]) * 8 / 1000000 > 300
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "Inbound tinggi: {{ $labels.instance }}"
          description: "Inbound traffic di {{ $labels.instance }} lebih dari 300 Mbps selama 5 menit."

      - alert: HighNetworkTransmitMbps
        expr: rate(node_network_transmit_bytes_total{device!~"lo"}[2m]) * 8 / 1000000 > 300
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "Outbound tinggi: {{ $labels.instance }}"
          description: "Outbound traffic di {{ $labels.instance }} lebih dari 300 Mbps selama 5 menit."
YAML

cat > "$BASE/loki/loki-config.yml" <<'YAML'
auth_enabled: false

server:
  http_listen_port: 3100

common:
  path_prefix: /loki
  replication_factor: 1
  ring:
    kvstore:
      store: inmemory

schema_config:
  configs:
    - from: 2024-01-01
      store: tsdb
      object_store: filesystem
      schema: v13
      index:
        prefix: index_
        period: 24h

storage_config:
  filesystem:
    directory: /loki/chunks

limits_config:
  retention_period: 14d
  allow_structured_metadata: false

compactor:
  working_directory: /loki/compactor
  retention_enabled: true
  delete_request_store: filesystem
YAML

cat > "$BASE/alertmanager/alertmanager.yml" <<'YAML'
global:
  resolve_timeout: 5m

route:
  receiver: "telegram-todo"
  group_wait: 10s
  group_interval: 1m
  repeat_interval: 2h

receivers:
  - name: "telegram-todo"
    telegram_configs:
      - bot_token: "TODO_TELEGRAM_BOT_TOKEN"
        chat_id: TODO_TELEGRAM_CHAT_ID
        parse_mode: "HTML"
        message: |
          <b>{{ .Status | toUpper }}</b>
          {{ range .Alerts }}
          <b>{{ .Labels.alertname }}</b>
          Server: {{ .Labels.instance }}
          Severity: {{ .Labels.severity }}
          {{ .Annotations.description }}
          {{ end }}
YAML

mkdir -p "$BASE/grafana/provisioning/datasources"
cat > "$BASE/grafana/provisioning/datasources/datasources.yml" <<'YAML'
apiVersion: 1

datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://prometheus:9090
    isDefault: true

  - name: Loki
    type: loki
    access: proxy
    url: http://loki:3100
YAML

cd "$BASE"
docker compose up -d

ufw --force reset
ufw default deny incoming
ufw default allow outgoing
ufw allow from "$ADMIN_IP" to any port 22 proto tcp
ufw allow from "$ADMIN_IP" to any port 3000 proto tcp
ufw allow from "$ADMIN_IP" to any port 9090 proto tcp
ufw allow from "$ADMIN_IP" to any port 9093 proto tcp
ufw allow from "$SG_IP" to any port 3100 proto tcp
for ip in "${INDO_IPS[@]}"; do
  ufw allow from "$ip" to any port 3100 proto tcp
done
ufw --force enable

cat <<MSG

NeoProxy monitoring stack installed.

Grafana:
  URL : http://${MONITORING_IP}:3000
  User: admin
  Pass: ${GRAFANA_PASS}

Next:
1. Edit Telegram alert config:
   sudo nano ${BASE}/alertmanager/alertmanager.yml
2. Restart alertmanager:
   cd ${BASE} && sudo docker compose restart alertmanager
3. Install agents on Singapore and Indonesia proxy nodes.

Security:
- Grafana/Prometheus/Alertmanager allowed only from admin IP: ${ADMIN_IP}
- Loki allowed only from known proxy nodes.

MSG
