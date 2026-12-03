# Alerts and triggers

## Triggers in the templates

| Trigger | Severity | Condition | Macro to tune |
| --- | --- | --- | --- |
| Zabbix agent is not responding | Average | no `agent.ping` data for 5 minutes | |
| Host is unreachable by ping | High | 3 failed pings in a row | |
| Ping response time is high | Warning | average over 5 minutes above the limit (recovers at 70% of it) | `{$LAB.PING.LATENCY.WARN}` = 0.15 s |
| CPU utilization is high | Warning | average over 5 minutes above the limit (recovers 10 points lower) | `{$LAB.CPU.WARN}` = 90 |
| Memory utilization is high | Average | average over 5 minutes above the limit (recovers 5 points lower) | `{$LAB.MEM.WARN}` = 90 |
| Disk over N% full | Warning | last value above the limit | `{$LAB.DISK.WARN}` = 85 |
| Disk over N% full | High | last value above the limit (the warning is hidden while this is active) | `{$LAB.DISK.CRIT}` = 95 |
| Service is not active / not running | Average | systemd unit not `active`, or Windows service state not 0 | `{$LAB.LINUX.SERVICE.MATCHES}`, `{$LAB.WIN.SERVICE.MATCHES}` |
| Host restarted | Info | uptime under 10 minutes | |

Change a limit for one host: open the host > Macros > Inherited and host macros, and set the macro there.

## Example: a stricter rule for one host

Host > Macros: `{$LAB.CPU.WARN}` = `75`. The template trigger uses it immediately, no template change needed.

## Email alerts (steps, not tested)

1. Administration > Media types > Email. Fill in the SMTP server, port, a from address, and the user name and password of the mailbox. Use an app password, not your normal password, and use TLS. Press Test.
2. Users > Users > (your user) > Media > Add: type Email, your address, severities Average and above.
3. Alerts > Actions > Trigger actions > Create action: condition "Trigger severity is greater than or equals Average", operation "Send message to users" (your user, Email). Add a recovery operation to be told when it is fixed.
4. Test by setting a macro low on a host, for example `{$LAB.MEM.WARN}` = 1, wait for the problem, then remove the override.

Do not commit SMTP passwords. Set them in the web UI only.
