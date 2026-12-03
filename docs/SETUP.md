# Setup

Needs Docker with the Compose plugin, `openssl`, `curl` and `python3`.

## 1. Start the stack

```bash
./scripts/gen-env.sh        # creates .env with a random database password
docker compose up -d
docker compose ps           # all services should be "running" (postgres "healthy")
```

The first start takes a few minutes while the server creates the database. Check with `docker compose logs -f zabbix-server`.

Open `http://localhost:8080`. The default login is `Admin` / `zabbix` (published in the Zabbix docs). **Change it first**: User settings > Change password. Do not expose port 8080 or 10051 to the internet without HTTPS and a firewall.

## 2. Import the templates

1. Web UI: Users > API tokens > Create API token (for the Admin user). Copy the token.
2. Run:

```bash
ZABBIX_URL=http://localhost:8080 ZABBIX_API_TOKEN=paste-token-here ./scripts/import-templates.sh
```

Or import by hand: Data collection > Templates > Import, choose a file from `templates/`, keep "Create new" and "Update existing" ticked for all rows.

## 3. Check the built-in agent

The compose file starts one agent (host name `lab-agent`). The server image does not create it for you:

1. Data collection > Hosts > Create host.
2. Host name `lab-agent`, template `Lab Linux Basics`, host group `Linux servers`.
3. Interface: Agent, DNS name `zabbix-agent`, "Connect to" DNS, port `10050`.
4. After about two minutes, open Monitoring > Hosts > lab-agent > Latest data.

The agent container is not a systemd host, so the service discovery rule shows an error for it. That is expected. The ping items need `fping`, which is in the server image.

## 4. Add a Linux host

On the host:

```bash
# Ubuntu / Debian: add the Zabbix repository for your release first (https://www.zabbix.com/download),
# then:
sudo apt install zabbix-agent2
sudo sed -i 's/^Server=.*/Server=ZABBIX_SERVER_IP/' /etc/zabbix/zabbix_agent2.conf
sudo sed -i 's/^Hostname=.*/Hostname=my-linux-host/' /etc/zabbix/zabbix_agent2.conf
sudo systemctl enable --now zabbix-agent2
```

Allow TCP 10050 from the Zabbix server (for example `sudo ufw allow from ZABBIX_SERVER_IP to any port 10050 proto tcp`).

In the UI create a host with the same name, an Agent interface with the host IP, and link `Lab Linux Basics`. Zabbix agent 2 is needed for the systemd service discovery.

## 5. Add a Windows host

1. Download the Zabbix agent 2 MSI for Windows from https://www.zabbix.com/download_agents and install it. In the installer set the server to the IP of your Zabbix server and the host name to the name you will use in the UI.
2. Allow TCP 10050 in Windows Firewall from the Zabbix server.
3. In the UI create a host with that name, an Agent interface with the Windows IP, and link `Lab Windows Basics`.
4. Edit the macro `{$LAB.WIN.SERVICE.MATCHES}` on the host if you want other services watched (it is a regex on the service name).

## 6. Dashboard

Both templates carry a dashboard. Open Monitoring > Hosts, click the host name, then Dashboards, and pick "Lab Linux overview" or "Lab Windows overview".

## Stop and clean up

```bash
docker compose down          # keeps the data volume
docker compose down -v       # also deletes the database
```
