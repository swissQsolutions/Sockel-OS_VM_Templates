#!/bin/bash
# Sets up Zabbix at the first start of a Fedora CoreOS, as four containers in one pod: PostgreSQL, the
# server, agent 2 and the web page with nginx. Podman runs them, systemd starts and watches them
# (Quadlet, the files in /etc/containers/systemd).
# Started by zabbix-setup.service until it worked, so every step can be repeated.
set -euo pipefail
exec >> /var/log/zabbix-setup.log 2>&1
echo "== $(date)"
umask 077
secret() { [ -s "$1" ] || openssl rand -hex 12 > "$1"; cat "$1"; }
DB=$(secret /root/.zabbix-database)
ADMIN=$(secret /root/.zabbix-password)
umask 022
Q=/etc/containers/systemd
ZABBIX=centos-8.0-latest   # the series with long-term support

mkdir -p $Q
if [ ! -e /root/.zabbix-schema ]; then
  # From scratch if the last try was interrupted: half a database cannot be used
  systemctl stop zabbix-pod 2>/dev/null || true
  rm -f $Q/zabbix*
  podman volume rm -f zabbix-db > /dev/null
fi
podman secret rm zabbix-db > /dev/null 2>&1 || true
printf %s "$DB" | podman secret create zabbix-db - > /dev/null
for i in docker.io/library/postgres:17 docker.io/zabbix/zabbix-{server-pgsql,agent2,web-nginx-pgsql}:$ZABBIX; do podman pull -q "$i"; done

cat > $Q/zabbix.pod <<C
[Pod]
PodName=zabbix
PublishPort=443:8443
PublishPort=10051:10051
[Install]
WantedBy=multi-user.target
C
printf '[Volume]\nVolumeName=zabbix-db\n' > $Q/zabbix-db.volume
container() { # name, image, what it needs; more lines for [Container] from stdin
  cat > "$Q/$1.container" <<C
[Unit]
Description=Zabbix: $1
StartLimitIntervalSec=0
${3:+Requires=$3.service
After=$3.service}
[Container]
ContainerName=$1
Image=$2
Pod=zabbix.pod
AutoUpdate=registry
NoNewPrivileges=true
$(cat)
[Service]
Restart=always
RestartSec=3
TimeoutStartSec=300
[Install]
WantedBy=multi-user.target
C
}
# All in the pod share 127.0.0.1, and only from there the database can be reached
container zabbix-db docker.io/library/postgres:17 "" <<C
Volume=zabbix-db.volume:/var/lib/postgresql/data
Environment=POSTGRES_USER=zabbix POSTGRES_DB=zabbix POSTGRES_PASSWORD_FILE=/run/secrets/zabbix-db
Secret=zabbix-db
Exec=-c listen_addresses=127.0.0.1
HealthCmd=pg_isready -q -h 127.0.0.1 -U zabbix
HealthInterval=5s
HealthStartPeriod=60s
Notify=healthy
C
DATABASE="Environment=DB_SERVER_HOST=127.0.0.1 POSTGRES_USER=zabbix POSTGRES_DB=zabbix POSTGRES_PASSWORD_FILE=/run/secrets/zabbix-db
Secret=zabbix-db,mode=0444"
container zabbix-server docker.io/zabbix/zabbix-server-pgsql:$ZABBIX zabbix-db <<< "$DATABASE"
container zabbix-agent2 docker.io/zabbix/zabbix-agent2:$ZABBIX "" <<C
Environment=ZBX_SERVER_HOST=127.0.0.1 "ZBX_HOSTNAME=Zabbix server"
C
systemctl daemon-reload
systemctl start zabbix-pod zabbix-db zabbix-server zabbix-agent2

sql() { podman exec zabbix-db psql -v ON_ERROR_STOP=1 -qAt -U zabbix "$@"; }
# The server makes the tables at its first start and listens when that is done
for i in $(seq 120); do
  podman exec zabbix-server bash -c '</dev/tcp/127.0.0.1/10051' 2>/dev/null && sql -c 'select mandatory from dbversion' && break
  [ "$i" != 120 ] || { echo "the server does not start"; podman logs --tail 20 zabbix-server; exit 1; }
  sleep 2
done
touch /root/.zabbix-schema

# The known standard password never works, not even for a moment: the web page starts after this
sql postgres -c "create extension if not exists pgcrypto"
HASH=$(sql postgres -c "select crypt('$ADMIN', gen_salt('bf', 10))")
[ "$(sql -c "update users set passwd='$HASH' where username='Admin' returning username")" = Admin ]

# HTTPS with a certificate of its own
T=/etc/zabbix-web; mkdir -p $T
[ -s $T/dhparam.pem ] || {
  openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 3650 -subj "/CN=$(hostname -f)" \
    -addext "subjectAltName=DNS:$(hostname -f),DNS:$(hostname -s)" -keyout $T/ssl.key -out $T/ssl.crt
  openssl dhparam -dsaparam -out $T/dhparam.pem 2048
}
# Only for the user that the web page runs as in its container
chown "$(podman run --rm --network none --entrypoint id docker.io/zabbix/zabbix-web-nginx-pgsql:$ZABBIX -u)" $T/ssl.key
chmod 400 $T/ssl.key
container zabbix-web docker.io/zabbix/zabbix-web-nginx-pgsql:$ZABBIX zabbix-server <<C
$DATABASE
Environment=ZBX_SERVER_HOST=127.0.0.1 ZBX_SERVER_NAME=$(hostname -s) PHP_TZ=$(timedatectl show -P Timezone)
Volume=$T:/etc/ssl/nginx:ro,Z
C
systemctl daemon-reload
systemctl start zabbix-web

for _ in $(seq 60); do
  if curl -fsk -m 5 -H 'Content-Type: application/json-rpc' -d "{\"jsonrpc\":\"2.0\",\"method\":\"user.login\",\"params\":{\"username\":\"Admin\",\"password\":\"$ADMIN\"},\"id\":1}" https://127.0.0.1/api_jsonrpc.php | grep -q '"result"'; then
    mv /root/.zabbix-password /root/zabbix-password
    echo "ready"
    exit 0
  fi
  sleep 5
done
echo "the web page does not answer"; podman logs --tail 20 zabbix-web
exit 1
