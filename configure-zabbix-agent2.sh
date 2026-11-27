#!/bin/bash

set -eu

config=/etc/zabbix/zabbix_agent2.conf
name_file=/var/lib/zabbix-auto-reg/hostname
prefix=spos-debian13-moskalova

echo "=== Konfigurace Zabbix Agent 2 ==="

# Vytvoření adresáře pro uložení názvu hosta
install -d -m 0755 /var/lib/zabbix-auto-reg

# Jedinečný název se vytvoří pouze jednou
if [ ! -s "$name_file" ]; then
    id=$(tr -d '-' < /proc/sys/kernel/random/uuid | cut -c1-12)
    printf '%s-%s\n' "$prefix" "$id" > "$name_file"
    chmod 0644 "$name_file"
fi

hostname=$(cat "$name_file")

# Kontrola správnosti názvu
if ! printf '%s\n' "$hostname" | grep -Eq "^${prefix}-[[:xdigit:]]{12}$"; then
    echo "Neplatny nazev hosta: $hostname" >&2
    exit 1
fi

# Záloha původní konfigurace
if [ ! -f "${config}.orig" ]; then
    cp -p "$config" "${config}.orig"
fi

# Odstranění starých nastavení
sed -i -E \
'/^[[:space:]#]*(Hostname|Server|ServerActive|HostMetadata)=/d' \
"$config"

# Nastavení komunikace s vlastním Zabbix Serverem
cat >> "$config" <<EOF

# Nastaveni pro OSY 2026
Hostname=$hostname
Server=127.0.0.1
ServerActive=127.0.0.1
EOF

# Povolení a restart agenta
systemctl enable zabbix-agent2
systemctl restart zabbix-agent2

# Kontrola služby
systemctl is-active --quiet zabbix-agent2

echo "Zabbix Agent 2 uspesne nakonfigurovan."
echo "Nazev hosta: $hostname"
echo "Zabbix Server: 127.0.0.1"