# SIEM Design: Wazuh monitoring of FW-HQ (GNS3 lab)

This document describes the SIEM part of the lab as it was actually built and tested on 4 December 2026. Nothing here is claimed that was not run. Open items are listed at the end.

## 1. Goal

Make the FW-HQ firewall in the GNS3 recreation (`enterprise-wan-mini`) report every packet it drops to a central SIEM, so a blocked connection becomes a searchable, severity-rated alert.

## 2. Components

| Component | Detail |
|---|---|
| SIEM | Wazuh 4.14.11 all-in-one OVA (manager, Filebeat, indexer, dashboard) |
| Hypervisor | VMware Workstation, 16 GB laptop |
| Wazuh VM | 4 GB RAM plus a 2 GB swap file, static IP 192.168.74.10/24 |
| GNS3 VM | 192.168.74.128 |
| Log source | FW-HQ, an Alpine Linux container running nftables |
| Management network | VMware Host-only, 192.168.74.0/24 |

## 3. Management network

FW-HQ gets a fourth interface, `eth3` (192.168.74.20/24), cabled in GNS3 to a Cloud node. The Cloud node bridges a third Host-only adapter (`eth2`) on the GNS3 VM, which puts FW-HQ on the same Layer 2 segment as the Wazuh VM.

This network is out-of-band. It is not part of any firewall zone, nothing is routed through it, and the Wazuh VM has no gateway or DNS configured. The `input` chain on FW-HQ only accepts from `eth0` and loopback, so FW-HQ's management address is not a service open to other zones.

GNS3 behaviour worth knowing: container interfaces only exist for cabled adapters, and the adapter count cannot be changed while links exist. Changing FW-HQ from 3 to 4 adapters meant deleting its links and redrawing them.

## 4. Why syslog and not the Wazuh agent

The lab containers are Alpine Linux. Alpine is not a supported platform for the Wazuh agent, so FW-HQ forwards its logs over syslog instead. BusyBox `syslogd` is already present, so nothing had to be installed.

Syslog over UDP has no authentication and no encryption. The manager accepts it only from 192.168.74.20 (`<allowed-ips>`) and listens only on 192.168.74.10 (`<local_ip>`), on an isolated Host-only network. That is acceptable for a lab and would not be for production.

## 5. Data flow

1. The last rule of the nftables `forward` chain is `log prefix "FW-DROP: " group 1`. Anything not accepted by an earlier rule reaches it and is then dropped by the chain policy.
2. `log ... group 1` sends the packet to NFLOG group 1.
3. `fwlog.sh` runs `tcpdump -n -l -q -i nflog:1` and pipes each line into `logger -t fw-hq "FW-DROP: $line"`.
4. BusyBox `syslogd -R 192.168.74.10:514` forwards the message over UDP to the Wazuh manager.
5. The manager's syslog `<remote>` block receives it. Wazuh splits off the timestamp, hostname and program name (`fw-hq`), then custom rule 100100 matches `FW-DROP` in the message and raises a level 7 alert.
6. Filebeat ships the alert to the indexer and it appears in the dashboard.

`fw.sh` starts `fwlog.sh` in the background, so the capture and forwarder come up with the firewall.

## 6. Design decisions

- **Program name `fw-hq`, not `kernel`.** A first test used `kernel` as the program name. Wazuh's built-in rule 4100 (level 0) claimed it, so no alert was generated. Using `fw-hq` avoids that decoder and rule 100100 fires. The tag `FW-DROP` stays in the message body because `<match>` only searches the message after the header.
- **Level 7.** Higher than informational events, so drops stand out in the dashboard.
- **Guard in `fwlog.sh`.** An empty `read` line is skipped. A blank `FW-DROP:` alert appeared once when an old capture process was killed, and the guard was added afterwards.
- **Boot timeout.** On 4 GB the manager waits a long time for the indexer, and systemd gave up and marked it failed even though it later worked. The override `TimeoutStartSec=300` was added (see `05-Cybersecurity/wazuh/wazuh-manager-timeout.conf`).

## 7. Test results

All counts are from rule 100100 alerts in `/var/ossec/logs/alerts/alerts.log`.

| Test | Traffic | Alerts before | Alerts after |
|---|---|---|---|
| DMZ to internal | DMZ-SRV1 (172.16.10.10) pings 10.10.10.10, dropped by FW-HQ | 10 | 12 |
| Outside probe | host on the ISP side (203.0.113.10) pings 10.10.10.10, dropped by FW-HQ | 12 | 14 |

The dashboard showed a total of 14. Each ping produced two alerts, one per dropped echo request.

Rule logic was also checked with `wazuh-logtest` on a hand-typed line (rule 100100, level 7, "Alert to be generated"). That is a rule test, not a firewall capture.

Screenshots are in `08-Screenshots`:

- `siem-01-dashboard-total.png`: dashboard total
- `siem-02-events-table.png`: events table
- `siem-03-alert-details.png`: alert details
- `siem-04-fw-forward-chain.png`: the forward chain on FW-HQ
- `siem-05-capture-running.png`: `tcpdump` and `syslogd` running
- `siem-06-alert-log.png`: alert count 14 and the matching lines
- `siem-07-rule-test.png`: `wazuh-logtest`, hand-typed line
- `siem-08-gns3-topology-cloud.png`: GNS3 topology with FW-HQ eth3 linked to Cloud1 (the management link to Wazuh)

## 8. Known limitations

- tcpdump lines from `nflog` carry no interface names, so an alert shows source and destination addresses but not which interface the packet entered.
- Only forward-chain drops are logged. Packets dropped by the `input` chain are not.
- FW-HQ containers keep UTC while the Wazuh VM runs IST (Asia/Kolkata), so timestamps inside a log line and in the Wazuh header differ by 5 hours 30 minutes.
- The lab has no internet access, so the Wazuh vulnerability feed is not used.
- Memory is tight on a 16 GB laptop: Wazuh runs at 4 GB with swap, and the GNS3 VM competes for the rest.
- UDP syslog can lose messages and is unauthenticated (see section 4).

## 9. Open items

- The 300-second manager timeout has not been proven by a cold boot yet.
- The default internal passwords (kibanaserver, wazuh, wazuh-wui) have not been changed yet. Only the admin and login accounts have.
- A second confirmation that the temporary route removal on ISP-R1 was undone.
