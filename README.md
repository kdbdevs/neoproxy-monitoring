# NeoProxy Production Monitoring

Stack:
- Grafana: dashboard
- Prometheus: metrics database
- Alertmanager: alert routing
- Loki: log database
- Promtail: log shipper on proxy nodes
- Node Exporter: VPS metrics agent on every node

Topology:
- Monitoring VPS: runs Grafana + Prometheus + Loki + Alertmanager
- Singapore Proxy: node_exporter + promtail + Squid logs + exit healthcheck
- Indonesia Exit Proxies: node_exporter + promtail + Squid logs

Proxy nodes:
- Singapore front proxy: 143.198.80.107
- Indo exits:
  - 116.206.196.222
  - 116.206.196.224
  - 116.206.196.229
  - 116.206.196.230
  - 116.206.196.231
  - 116.206.196.233
  - 116.206.196.234
  - 116.206.196.235

## Install Order

1. Prepare a separate Ubuntu 24 Monitoring VPS.
2. On Monitoring VPS, run:

```bash
sudo bash monitoring/install_monitoring_stack.sh YOUR_MONITORING_PUBLIC_IP YOUR_ADMIN_IP
```

Example:

```bash
sudo bash monitoring/install_monitoring_stack.sh 1.2.3.4 5.6.7.8
```

3. On Singapore proxy VPS, run:

```bash
sudo bash agent/install_proxy_agent.sh MONITORING_IP sg-proxy front-proxy singapore none
sudo bash sg/install_sg_healthcheck.sh
```

4. On every Indonesia exit VPS, run:

```bash
sudo bash agent/install_proxy_agent.sh MONITORING_IP id-exit-1 exit-proxy indonesia indo1
sudo bash agent/install_proxy_agent.sh MONITORING_IP id-exit-2 exit-proxy indonesia indo2
sudo bash agent/install_proxy_agent.sh MONITORING_IP id-exit-3 exit-proxy indonesia indo3
sudo bash agent/install_proxy_agent.sh MONITORING_IP id-exit-4 exit-proxy indonesia indo4
sudo bash agent/install_proxy_agent.sh MONITORING_IP id-exit-5 exit-proxy indonesia indo5
sudo bash agent/install_proxy_agent.sh MONITORING_IP id-exit-6 exit-proxy indonesia indo6
sudo bash agent/install_proxy_agent.sh MONITORING_IP id-exit-7 exit-proxy indonesia indo7
sudo bash agent/install_proxy_agent.sh MONITORING_IP id-exit-8 exit-proxy indonesia indo8
```

5. Open Grafana:

```text
http://MONITORING_IP:3000
```

Default login:

```text
user: admin
pass: CHANGE_ME_NeoProxy_2026!
```

Change password immediately.

## Important Ports

Monitoring VPS:
- 3000 Grafana, allow only admin IP
- 9090 Prometheus, allow only admin IP or localhost/VPN
- 9093 Alertmanager, allow only admin IP or localhost/VPN
- 3100 Loki, allow only proxy nodes

Proxy Nodes:
- 9100 Node Exporter, allow only Monitoring VPS
- 9080 Promtail local only by default

## Telegram Alerts

Edit:

```bash
sudo nano /opt/neoproxy-monitoring/alertmanager/alertmanager.yml
```

Replace:
- `TODO_TELEGRAM_BOT_TOKEN`
- `TODO_TELEGRAM_CHAT_ID`

Then restart:

```bash
cd /opt/neoproxy-monitoring
sudo docker compose restart alertmanager
```

## Useful Grafana LogQL

Singapore logs:

```logql
{instance="sg-proxy", job="squid"}
```

Port 3121 logs:

```logql
{instance="sg-proxy", job="squid"} |= "port=3121"
```

User logs:

```logql
{job="squid"} |= "user=neoproxy"
```

Proxy errors:

```logql
{job="squid"} |~ "status=403|status=407|status=500|status=502|status=503|status=504"
```

Exit healthcheck:

```logql
{job="proxy-health"}
```

Timeout healthcheck:

```logql
{job="proxy-health"} |= "http_code=000"
```

## Useful PromQL

CPU:

```promql
100 - (avg by(instance) (rate(node_cpu_seconds_total{mode="idle"}[2m])) * 100)
```

RAM:

```promql
(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100
```

Disk:

```promql
(1 - (node_filesystem_avail_bytes{fstype!~"tmpfs|overlay"} / node_filesystem_size_bytes{fstype!~"tmpfs|overlay"})) * 100
```

Network receive Mbps:

```promql
rate(node_network_receive_bytes_total{device!~"lo"}[2m]) * 8 / 1000000
```

Network transmit Mbps:

```promql
rate(node_network_transmit_bytes_total{device!~"lo"}[2m]) * 8 / 1000000
```
