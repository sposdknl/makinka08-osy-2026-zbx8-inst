#!/bin/bash

set -Eeuo pipefail

export DEBIAN_FRONTEND=noninteractive

echo "======================================"
echo " Instalace Zabbix Server 8.0 LTS"
echo " Debian 13"
echo "======================================"

# 1. Aktualizace a zakladni balicky

echo "=== Aktualizace systemu ==="

apt-get update

apt-get install -y \
    wget \
    curl \
    ca-certificates \
    openssl \
    mariadb-server \
    apache2 \
    php \
    php-mysql

# 2. Instalace oficialniho repozitare Zabbix 8.0

echo "=== Repozitar Zabbix 8.0 ==="

cd /tmp

wget -q -O zabbix-release.deb \
https://repo.zabbix.com/zabbix/8.0/release/debian/pool/main/z/zabbix-release/zabbix-release_latest+debian13_all.deb

dpkg -i zabbix-release.deb

apt-get update

# 3. Instalace Zabbix serveru, webu a agenta

echo "=== Instalace Zabbix balicku ==="

apt-get install -y \
    zabbix-server-mysql \
    zabbix-frontend-php \
    zabbix-apache-conf \
    zabbix-sql-scripts \
    zabbix-agent2

# 4. Spusteni MariaDB

echo "=== Spusteni MariaDB ==="

systemctl enable --now mariadb

# 5. Vytvoreni databazoveho hesla

echo "=== Priprava databaze ==="

umask 077

SECRET_FILE="/root/.zabbix-db-password"

if [ ! -s "$SECRET_FILE" ]; then
    openssl rand -hex 24 > "$SECRET_FILE"
    chmod 600 "$SECRET_FILE"
fi

DB_PASSWORD=$(cat "$SECRET_FILE")

# 6. Vytvoreni databaze a uzivatele

mariadb <<SQL
CREATE DATABASE IF NOT EXISTS zabbix
CHARACTER SET utf8mb4
COLLATE utf8mb4_bin;

CREATE USER IF NOT EXISTS 'zabbix'@'localhost'
IDENTIFIED BY '${DB_PASSWORD}';

ALTER USER 'zabbix'@'localhost'
IDENTIFIED BY '${DB_PASSWORD}';

GRANT ALL PRIVILEGES ON zabbix.*
TO 'zabbix'@'localhost';

FLUSH PRIVILEGES;
SQL

# 7. Import databazoveho schematu pouze jednou

echo "=== Import databazoveho schematu ==="

TABLE_COUNT=$(mariadb -Nse "
SELECT COUNT(*)
FROM information_schema.tables
WHERE table_schema='zabbix';
")

if [ "$TABLE_COUNT" -eq 0 ]; then

    zcat /usr/share/zabbix/sql-scripts/mysql/server.sql.gz \
|   mariadb --default-character-set=utf8mb4 zabbix

else

    DBVERSION_EXISTS=$(mariadb -Nse "
    SELECT COUNT(*)
    FROM information_schema.tables
    WHERE table_schema='zabbix'
    AND table_name='dbversion';
    ")

    if [ "$DBVERSION_EXISTS" -eq 1 ]; then
        echo "Schema jiz existuje, import se preskakuje."
    else
        echo "CHYBA: Databaze obsahuje nekompletni schema." >&2
        exit 1
    fi

fi

# 8. Konfigurace Zabbix serveru

echo "=== Konfigurace Zabbix serveru ==="

SERVER_CONFIG="/etc/zabbix/zabbix_server.conf"

sed -i -E \
'/^[[:space:]#]*(DBName|DBUser|DBPassword|DBHost|DBPort)=/d' \
"$SERVER_CONFIG"

cat >> "$SERVER_CONFIG" <<EOF

DBName=zabbix
DBUser=zabbix
DBPassword=${DB_PASSWORD}
DBHost=localhost
EOF

# 9. Konfigurace weboveho rozhrani

echo "=== Konfigurace weboveho rozhrani ==="

cat > /usr/share/zabbix/ui/conf/zabbix.conf.php <<EOF
<?php

\$DB['TYPE'] = 'MYSQL';
\$DB['SERVER'] = 'localhost';
\$DB['PORT'] = '0';
\$DB['DATABASE'] = 'zabbix';
\$DB['USER'] = 'zabbix';
\$DB['PASSWORD'] = '${DB_PASSWORD}';
\$DB['SCHEMA'] = '';

\$ZBX_SERVER = 'localhost';
\$ZBX_SERVER_PORT = '10051';
\$ZBX_SERVER_NAME = 'spos-debian13-moskalova';

\$IMAGE_FORMAT_DEFAULT = IMAGE_FORMAT_PNG;
EOF

chown root:www-data /usr/share/zabbix/ui/conf/zabbix.conf.php
chmod 640 /usr/share/zabbix/ui/conf/zabbix.conf.php

# 10. Nastaveni casove zony

echo "=== Nastaveni casove zony ==="

PHP_VERSION=$(php -r 'echo PHP_MAJOR_VERSION.".".PHP_MINOR_VERSION;')

cat > "/etc/php/${PHP_VERSION}/apache2/conf.d/99-zabbix-timezone.ini" <<EOF
date.timezone = Europe/Prague
EOF

# 11. Konfigurace Zabbix Agent 2

echo "=== Konfigurace Zabbix Agent 2 ==="

AGENT_CONFIG="/etc/zabbix/zabbix_agent2.conf"

sed -i -E \
'/^[[:space:]#]*(Hostname|Server|ServerActive|HostMetadata)=/d' \
"$AGENT_CONFIG"

cat >> "$AGENT_CONFIG" <<EOF

# Nastaveni pro OSY 2026
Hostname=spos-debian13-moskalova
Server=127.0.0.1
ServerActive=127.0.0.1
EOF

# 12. Spusteni a povoleni sluzeb

echo "=== Spousteni sluzeb ==="

systemctl enable --now mariadb
systemctl enable --now zabbix-server
systemctl enable --now zabbix-agent2
systemctl enable --now apache2

systemctl restart zabbix-server
systemctl restart zabbix-agent2
systemctl restart apache2

# 13. Kontrola sluzeb

echo "=== Kontrola sluzeb ==="

for SERVICE in mariadb zabbix-server zabbix-agent2 apache2; do

    if systemctl is-active --quiet "$SERVICE"; then
        echo "$SERVICE: ACTIVE"
    else
        echo "CHYBA: $SERVICE nebezi!" >&2
        exit 1
    fi

done

echo "======================================"
echo " Instalace dokoncena!"
echo " Web: http://127.0.0.1:8080/zabbix"
echo " Host: spos-debian13-moskalova"
echo "======================================"