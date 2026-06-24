#!/usr/bin/env bash
set -Eeuo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Run as root/sudo"
  exit 1
fi

apt-get update
apt-get install -y curl cron

cat > /usr/local/bin/neoproxy-check-indo-exits.sh <<'SCRIPT'
#!/bin/bash
LOG="/var/log/proxy-exit-health.log"
DATE=$(date '+%Y-%m-%d %H:%M:%S')

declare -A EXITS
EXITS["indo1"]="116.206.196.222:3128"
EXITS["indo2"]="116.206.196.224:3128"
EXITS["indo3"]="116.206.196.229:3128"
EXITS["indo4"]="116.206.196.230:3128"
EXITS["indo5"]="116.206.196.231:3128"
EXITS["indo6"]="116.206.196.233:3128"
EXITS["indo7"]="116.206.196.234:3128"
EXITS["indo8"]="116.206.196.235:3128"

for NAME in indo1 indo2 indo3 indo4 indo5 indo6 indo7 indo8; do
  PROXY="${EXITS[$NAME]}"
  RESULT=$(curl -x "http://$PROXY" -s -o /dev/null \
    -w "http_code=%{http_code} time_total=%{time_total} remote_ip=%{remote_ip}" \
    --connect-timeout 5 \
    --max-time 12 \
    https://ifconfig.me)

  echo "$DATE exit=$NAME proxy=$PROXY $RESULT" >> "$LOG"
done
SCRIPT

chmod +x /usr/local/bin/neoproxy-check-indo-exits.sh

cat > /etc/cron.d/neoproxy-exit-health <<'CRON'
* * * * * root /usr/local/bin/neoproxy-check-indo-exits.sh
CRON

/usr/local/bin/neoproxy-check-indo-exits.sh

echo "Singapore exit healthcheck installed. Log: /var/log/proxy-exit-health.log"
