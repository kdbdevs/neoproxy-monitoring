# Quick Commands

## Assumption

Replace these before running:

```text
MONITORING_IP = your Monitoring VPS public IP
ADMIN_IP      = your current office/home public IP allowed to open Grafana
```

## 1. Install Monitoring Stack

On your Monitoring VPS:

```bash
sudo bash monitoring/install_monitoring_stack.sh MONITORING_IP ADMIN_IP
```

## 2. Install Agent on Singapore Proxy

Upload scripts:

```bash
scp -i ~/.ssh/id_ed25519_vps agent/install_proxy_agent.sh root@143.198.80.107:/root/
scp -i ~/.ssh/id_ed25519_vps sg/install_sg_healthcheck.sh root@143.198.80.107:/root/
```

Run:

```bash
ssh -i ~/.ssh/id_ed25519_vps root@143.198.80.107 "sudo bash /root/install_proxy_agent.sh MONITORING_IP sg-proxy front-proxy singapore none && sudo bash /root/install_sg_healthcheck.sh"
```

If using user `neoproxy`:

```bash
scp -i ~/.ssh/id_ed25519_vps agent/install_proxy_agent.sh neoproxy@143.198.80.107:/home/neoproxy/
scp -i ~/.ssh/id_ed25519_vps sg/install_sg_healthcheck.sh neoproxy@143.198.80.107:/home/neoproxy/
ssh -i ~/.ssh/id_ed25519_vps neoproxy@143.198.80.107 "sudo bash /home/neoproxy/install_proxy_agent.sh MONITORING_IP sg-proxy front-proxy singapore none && sudo bash /home/neoproxy/install_sg_healthcheck.sh"
```

## 3. Install Agents on Indonesia Exits

### Indo 1

```bash
scp -i ~/.ssh/id_ed25519_vps agent/install_proxy_agent.sh neoproxy@116.206.196.222:/home/neoproxy/
ssh -i ~/.ssh/id_ed25519_vps neoproxy@116.206.196.222 "sudo bash /home/neoproxy/install_proxy_agent.sh MONITORING_IP id-exit-1 exit-proxy indonesia indo1"
```

### Indo 2

```bash
scp -i ~/.ssh/id_ed25519_vps agent/install_proxy_agent.sh neoproxy@116.206.196.224:/home/neoproxy/
ssh -i ~/.ssh/id_ed25519_vps neoproxy@116.206.196.224 "sudo bash /home/neoproxy/install_proxy_agent.sh MONITORING_IP id-exit-2 exit-proxy indonesia indo2"
```

### Indo 3

```bash
scp -i ~/.ssh/id_ed25519_vps agent/install_proxy_agent.sh neoproxy@116.206.196.229:/home/neoproxy/
ssh -i ~/.ssh/id_ed25519_vps neoproxy@116.206.196.229 "sudo bash /home/neoproxy/install_proxy_agent.sh MONITORING_IP id-exit-3 exit-proxy indonesia indo3"
```

### Indo 4

```bash
scp -i ~/.ssh/id_ed25519_vps agent/install_proxy_agent.sh neoproxy@116.206.196.230:/home/neoproxy/
ssh -i ~/.ssh/id_ed25519_vps neoproxy@116.206.196.230 "sudo bash /home/neoproxy/install_proxy_agent.sh MONITORING_IP id-exit-4 exit-proxy indonesia indo4"
```

### Indo 5

```bash
scp -i ~/.ssh/id_ed25519_vps agent/install_proxy_agent.sh neoproxy@116.206.196.231:/home/neoproxy/
ssh -i ~/.ssh/id_ed25519_vps neoproxy@116.206.196.231 "sudo bash /home/neoproxy/install_proxy_agent.sh MONITORING_IP id-exit-5 exit-proxy indonesia indo5"
```

### Indo 6

```bash
scp -i ~/.ssh/id_ed25519_vps agent/install_proxy_agent.sh neoproxy@116.206.196.233:/home/neoproxy/
ssh -i ~/.ssh/id_ed25519_vps neoproxy@116.206.196.233 "sudo bash /home/neoproxy/install_proxy_agent.sh MONITORING_IP id-exit-6 exit-proxy indonesia indo6"
```

### Indo 7

```bash
scp -i ~/.ssh/id_ed25519_vps agent/install_proxy_agent.sh neoproxy@116.206.196.234:/home/neoproxy/
ssh -i ~/.ssh/id_ed25519_vps neoproxy@116.206.196.234 "sudo bash /home/neoproxy/install_proxy_agent.sh MONITORING_IP id-exit-7 exit-proxy indonesia indo7"
```

### Indo 8

```bash
scp -i ~/.ssh/id_ed25519_vps agent/install_proxy_agent.sh neoproxy@116.206.196.235:/home/neoproxy/
ssh -i ~/.ssh/id_ed25519_vps neoproxy@116.206.196.235 "sudo bash /home/neoproxy/install_proxy_agent.sh MONITORING_IP id-exit-8 exit-proxy indonesia indo8"
```

## 4. Check Services

On every proxy node:

```bash
systemctl status node_exporter --no-pager
systemctl status promtail --no-pager
```

On Singapore:

```bash
tail -f /var/log/proxy-exit-health.log
```

On Monitoring VPS:

```bash
cd /opt/neoproxy-monitoring
sudo docker compose ps
sudo docker compose logs -f prometheus
sudo docker compose logs -f loki
```

## 5. Grafana

Open:

```text
http://MONITORING_IP:3000
```

Login:

```text
admin
CHANGE_ME_NeoProxy_2026!
```
