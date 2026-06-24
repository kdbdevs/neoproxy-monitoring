#!/usr/bin/env bash
set -Eeuo pipefail

MONITORING_IP="${1:-}"
INSTANCE="${2:-}"
ROLE="${3:-}"
COUNTRY="${4:-}"
EXIT="${5:-none}"

if [[ -z "$MONITORING_IP" || -z "$INSTANCE" || -z "$ROLE" || -z "$COUNTRY" ]]; then
  echo "Usage: sudo bash install_proxy_agent.sh MONITORING_IP INSTANCE ROLE COUNTRY EXIT"
  echo "Example SG : sudo bash install_proxy_agent.sh 1.2.3.4 sg-proxy front-proxy singapore none"
  echo "Example ID : sudo bash install_proxy_agent.sh 1.2.3.4 id-exit-1 exit-proxy indonesia indo1"
  exit 1
fi

if [[ $EUID -ne 0 ]]; then
  echo "Run as root/sudo"
  exit 1
fi

apt-get update
apt-get install -y curl wget unzip ufw logrotate ca-certificates

# node_exporter
NODE_VERSION="1.8.2"
if ! id node_exporter >/dev/null 2>&1; then
  useradd --no-create-home --shell /usr/sbin/nologin node_exporter
fi
cd /tmp
curl -fsSLO "https://github.com/prometheus/node_exporter/releases/download/v${NODE_VERSION}/node_exporter-${NODE_VERSION}.linux-amd64.tar.gz"
tar xzf "node_exporter-${NODE_VERSION}.linux-amd64.tar.gz"
cp "node_exporter-${NODE_VERSION}.linux-amd64/node_exporter" /usr/local/bin/node_exporter
chown node_exporter:node_exporter /usr/local/bin/node_exporter

cat > /etc/systemd/system/node_exporter.service <<'SERVICE'
[Unit]
Description=Node Exporter
After=network.target

[Service]
User=node_exporter
Group=node_exporter
Type=simple
ExecStart=/usr/local/bin/node_exporter
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
SERVICE

# promtail
PROMTAIL_VERSION="2.9.8"
cd /tmp
curl -fsSLO "https://github.com/grafana/loki/releases/download/v${PROMTAIL_VERSION}/promtail-linux-amd64.zip"
unzip -o promtail-linux-amd64.zip
mv -f promtail-linux-amd64 /usr/local/bin/promtail
chmod +x /usr/local/bin/promtail
mkdir -p /etc/promtail /var/lib/promtail

if [[ "$ROLE" == "front-proxy" ]]; then
  cat > /etc/promtail/config.yml <<YAML
server:
  http_listen_port: 9080
  grpc_listen_port: 0

positions:
  filename: /var/lib/promtail/positions.yml

clients:
  - url: http://${MONITORING_IP}:3100/loki/api/v1/push

scrape_configs:
  - job_name: squid-singapore
    static_configs:
      - targets:
          - localhost
        labels:
          job: squid
          instance: ${INSTANCE}
          role: ${ROLE}
          country: ${COUNTRY}
          __path__: /var/log/squid/*.log

  - job_name: proxy-health
    static_configs:
      - targets:
          - localhost
        labels:
          job: proxy-health
          instance: ${INSTANCE}
          role: ${ROLE}
          country: ${COUNTRY}
          __path__: /var/log/proxy-exit-health.log
YAML
else
  cat > /etc/promtail/config.yml <<YAML
server:
  http_listen_port: 9080
  grpc_listen_port: 0

positions:
  filename: /var/lib/promtail/positions.yml

clients:
  - url: http://${MONITORING_IP}:3100/loki/api/v1/push

scrape_configs:
  - job_name: squid-indonesia
    static_configs:
      - targets:
          - localhost
        labels:
          job: squid
          instance: ${INSTANCE}
          role: ${ROLE}
          country: ${COUNTRY}
          exit: ${EXIT}
          __path__: /var/log/squid/*.log
YAML
fi

cat > /etc/systemd/system/promtail.service <<'SERVICE'
[Unit]
Description=Promtail
After=network.target

[Service]
Type=simple
ExecStart=/usr/local/bin/promtail -config.file=/etc/promtail/config.yml
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
SERVICE

# logrotate
cat > /etc/logrotate.d/neoproxy-squid <<'CONF'
/var/log/squid/*.log /var/log/proxy-exit-health.log {
    daily
    rotate 14
    compress
    missingok
    notifempty
    copytruncate
}
CONF

systemctl daemon-reload
systemctl enable node_exporter promtail
systemctl restart node_exporter promtail

ufw allow from "$MONITORING_IP" to any port 9100 proto tcp || true

cat <<MSG

Agent installed on ${INSTANCE}.

Services:
  systemctl status node_exporter --no-pager
  systemctl status promtail --no-pager

Metrics:
  http://THIS_NODE_IP:9100/metrics

Logs shipped to:
  http://${MONITORING_IP}:3100

MSG
