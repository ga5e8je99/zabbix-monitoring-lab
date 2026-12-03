# zabbix-monitoring-lab

A small Zabbix 7.0 LTS monitoring lab: Docker Compose stack (PostgreSQL, Zabbix server, web, one Linux agent), two importable templates for Linux and Windows hosts (CPU, memory, disks, services, ping), a dashboard per template, trigger examples, and setup docs.

## What is in here

| Path | What |
| --- | --- |
| `docker-compose.yml` | PostgreSQL 16, Zabbix server, Zabbix web (nginx), Zabbix agent 2. Passwords come from `.env`. |
| `scripts/gen-env.sh` | Creates `.env` with a random database password. |
| `scripts/import-templates.sh` | Imports the templates through the Zabbix API (token or user and password, never saved). |
| `templates/lab-linux-basics.yaml` | Template "Lab Linux Basics". |
| `templates/lab-windows-basics.yaml` | Template "Lab Windows Basics". |
| `docs/SETUP.md` | Step by step setup, adding Linux and Windows hosts. |
| `docs/ALERTS.md` | Trigger list, tuning with macros, how to set up email alerts. |
| `tests/validate.sh` | Offline checks of the YAML and the compose file. |

## What the templates monitor

| Area | Linux | Windows |
| --- | --- | --- |
| Agent | `agent.ping`, alert after 5 minutes without data | same |
| Ping | `icmpping`, `icmppingsec` (checked from the server), alert on 3 failed pings and on slow replies | same |
| CPU | `system.cpu.util`, load average (5m); alert above `{$LAB.CPU.WARN}` (90) with a lower recovery level | `system.cpu.util` |
| Memory | `vm.memory.size[pused]`; alert above `{$LAB.MEM.WARN}` (90) | same |
| Disks | filesystem discovery, `% used` per filesystem; warning above `{$LAB.DISK.WARN}` (85), high above `{$LAB.DISK.CRIT}` (95) | same |
| Services | systemd unit discovery (Zabbix agent 2), units matching `{$LAB.LINUX.SERVICE.MATCHES}` (default ssh, sshd, cron, rsyslog) | Windows service discovery, names matching `{$LAB.WIN.SERVICE.MATCHES}` (default Spooler, W32Time, Dnscache, EventLog) |
| Uptime | alert when uptime is under 10 minutes (reboot) | same |

Each template also has 3 graphs and one dashboard ("Lab Linux overview", "Lab Windows overview": CPU, memory, ping and agent status values plus three graphs). Thresholds are template macros, so you can change them per host.

## Quick start

```bash
./scripts/gen-env.sh
docker compose up -d
# open http://localhost:8080, log in as Admin / zabbix (Zabbix default), change the password
# create an API token (Users > API tokens), then:
ZABBIX_API_TOKEN=... ./scripts/import-templates.sh
```

Then follow `docs/SETUP.md` to add a host.

## Testing: what ran and what did not

Docker was **not available** in the sandbox where this was built, so `docker-compose.yml` has **not been run**. It was parsed, and the registry confirmed that the four image tags exist (`CHECK_IMAGES=1 ./tests/validate.sh`).

To test the templates anyway, a real **Zabbix 7.0.32** server (official Ubuntu 22.04 packages from repo.zabbix.com) was started in an unprivileged chroot with MariaDB, the PHP frontend and Zabbix agent 2 running next to it. Against that:

- Both templates imported through the real API with `scripts/import-templates.sh`, and importing the same files a second time also worked (the UUIDs are stable). Items, triggers, discovery rules, graphs and dashboards were all accepted: 7 items, 6 triggers, 2 discovery rules, 3 graphs and 1 dashboard on the Linux template; 6 items, 6 triggers, 2 discovery rules, 3 graphs and 1 dashboard on the Windows template (counts from `template.get`).
- A host with the Linux template and a real agent 2: `agent.ping`, `system.cpu.util`, load average, uptime and `vm.memory.size[pused]` returned real values.
- Triggers: with the memory limit set to 1% on the host, the memory trigger fired and showed as a problem. The "restarted" trigger fired because the sandbox had been up for under 10 minutes.
- Filesystem discovery worked in an earlier run: it created disk items and the two disk triggers per filesystem (the sandbox only offered `/proc`, which is why pseudo filesystems are now excluded by `{$LAB.FS.TYPE.NOT_MATCHES}`). After that change, the sandbox had no filesystem left that passes the filter, so no disk items were produced in the final run.

Not tested:

- The Docker Compose stack as a whole (containers starting, agent reachable from the server by name, web on port 8080).
- ICMP ping items: the sandbox could not create raw sockets for `fping`, so those items were unsupported there. The official server image includes fping.
- systemd service discovery (no systemd or D-Bus in the sandbox, the discovery rule reported that error).
- The whole Windows template on a Windows agent. It imports, but no Windows agent was available, so `service.discovery`, `service.info` and Windows `system.cpu.util` have not returned data.
- The dashboards were accepted by the API but not looked at in a browser.
- Email alerts (see `docs/ALERTS.md`, steps only).

Please run the compose stack and add one Linux and one Windows host before relying on this.
