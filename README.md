# Zabbix Server 8.0 LTS – Debian 13
![popis obrazku](Images/zvire.png)

## Popis projektu
V rámci projektu jsem vytvořila virtuální server Debian 13 pomocí Vagrantu a VirtualBoxu. Automaticky jsem nainstalovala Zabbix Server 8.0 LTS, MariaDB, Apache, PHP a Zabbix Agent 2.

## Použité technologie
- Debian 13
- Vagrant a VirtualBox
- Zabbix Server 8.0 LTS
- MariaDB
- Apache a PHP
- Zabbix Agent 2

## Konfigurace serveru
- Hostname: `spos-debian13-moskalova`
- RAM: 2048 MB
- CPU: 2
- SSH: port 2206
- HTTP: port 8080

## Spuštění projektu

```bash
vagrant up
```

Připojení k serveru:

```bash
vagrant ssh
```

Opětovná konfigurace:

```bash
vagrant provision
```

## Webové rozhraní

Adresa: http://127.0.0.1:8080/zabbix

Výchozí přihlašovací údaje:
- Username: `Admin`
- Password: `zabbix`

## Instalace a zabezpečení
Instalace probíhá automaticky pomocí skriptu `provision.sh`. Databáze MariaDB používá kódování utf8mb4. Databázové heslo se generuje automaticky a ukládá se uvnitř virtuálního stroje.

## Ověření
Běh služeb ověřuji příkazy:

```bash
systemctl is-active mariadb
systemctl is-active zabbix-server
systemctl is-active zabbix-agent2
systemctl is-active apache2
```

Monitorování serveru probíhá pomocí Zabbix Agent 2 a šablony Linux by Zabbix agent.

## Snímky obrazovky
Složka `Images/` obsahuje snímky obrazovky dokumentující funkčnost projektu.

## Autor
Moskalová – OSY 2026
