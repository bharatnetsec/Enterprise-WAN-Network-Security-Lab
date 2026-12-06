# Enterprise WAN Network Security Lab

An enterprise network built three ways: a Cisco Packet Tracer design, a GNS3 + FRRouting recreation, and a Wazuh SIEM that collects firewall logs. All results here come from tests that were run and screenshotted.

## Components

| Part | Folder | Status |
|---|---|---|
| Packet Tracer (HQ, 2 branches, DMZ, ASA 5505) | `03-Packet-Tracer/` | Complete |
| GNS3 + FRR + nftables firewall | `02-GNS3/` | Complete |
| Wazuh SIEM (4.14.11) | `05-Cybersecurity/` | Complete, tested |
| Wireshark captures of the GNS3 firewall | `09-Wireshark/` | Complete, tested |
| Nmap scans of the DMZ server, outside and inside | `10-Nmap/` | Complete, tested |
| Firewall config files | `04-Network-Security/fw-hq/` | Current versions |
| Docs | `01-Architecture/`, `07-Documentation/` | |
| Screenshots | `08-Screenshots/` (SIEM), plus per-part `Screenshots/` | |

## Addressing

| Segment | Network |
|---|---|
| HQ users / servers / management | 10.10.10.0/24, 10.10.20.0/24, 10.10.30.0/24 |
| Branch 1 / Branch 2 users | 10.20.10.0/24, 10.30.10.0/24 |
| Inside link HQ-R1 to firewall | 192.168.1.0/24 |
| DMZ | 172.16.10.0/24 (DMZ-SRV1 .10, published as 198.51.100.3) |
| Outside | 198.51.100.0/29 |
| ISP test network | 203.0.113.0/24 |
| WAN links | 10.255.1.0/30, 10.255.1.4/30, 10.255.1.8/30, 10.255.2.0/30, 10.255.2.4/30 |
| SIEM management (GNS3 only) | 192.168.74.0/24 (Wazuh .10, FW-HQ .20) |

## Firewall policy

| From | To | Allowed |
|---|---|---|
| Inside | Outside, DMZ | Yes (outside via PAT) |
| Outside | DMZ-SRV1 | TCP 80 only |
| Outside | Inside | No |
| DMZ | Inside, Outside | No |

## Key results

- Packet Tracer: routing, NAT, DMZ publishing and the blocked paths are tested (`03-Packet-Tracer/Packet-Tracer-Test-Report.md`).
- GNS3: same policy reproduced with nftables (`02-GNS3/GNS3-Implementation.md`).
- SIEM: dropped packets on FW-HQ arrive in Wazuh as custom rule 100100 (level 7). A DMZ test took alerts from 10 to 12, an outside probe from 12 to 14; the dashboard showed 14 (`05-Cybersecurity/SIEM-Design.md`).
- Wireshark: captures on both sides of FW-HQ show an allowed web request translated by NAT, and a blocked port and ping that never reach the DMZ (`09-Wireshark/Wireshark-Traffic-Analysis.md`).
- Nmap: the same six ports on the DMZ server show 1 open and 5 filtered from outside, and 1 open and 5 closed from inside, matching the firewall policy, and the outside scan raised 13 Wazuh alerts, one per dropped probe (`10-Nmap/Nmap-Port-Scanning.md`).

## Not tested / known limitations

- Cold-boot start of the Wazuh manager with the extended timeout.
- Default internal Wazuh passwords (kibanaserver, wazuh, wazuh-wui) are unchanged; this is a lab only.
- Branch 2 is not built in GNS3; failover and performance were not tested.

## Troubleshooting

[Troubleshooting Log](07-Documentation/Troubleshooting-Log.md) (Packet Tracer and GNS3) and [SIEM Troubleshooting Log](07-Documentation/SIEM-Troubleshooting-Log.md).
