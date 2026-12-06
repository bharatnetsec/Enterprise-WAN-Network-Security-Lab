# Nmap Port Scanning and Firewall Verification

Port scans of the DMZ web server from the outside and from the inside of the GNS3 lab (`enterprise-wan-mini`), to see the firewall the way an outsider sees it and to check that what it exposes matches the policy in the main README. Both scans were captured in Wireshark. The Wazuh VM was off for Tests 1 and 2 and on for Test 3.

Files: `nmap-outside-scan.txt`, `nmap-inside-scan.txt`, `wazuh-detection-of-outside-scan.txt`, `nmap-outside-scan.pcapng`, `nmap-inside-scan.pcapng`, and `Screenshots/`.

## Changes made to the lab

The lab network has no internet access, so Nmap could not be installed inside the containers. The GNS3 VM does have internet, so the image was built there.

```
FROM lab/alpine-net:latest
RUN apk add --no-cache nmap
CMD ["/bin/sh"]
```

Built with `docker build -t lab/alpine-nmap .` (Nmap 7.99), then added as a GNS3 template `AlpineNmap` (1 adapter, start command `/bin/sh`, persistent `/root`). Two scanner nodes were added, each through a small Ethernet switch placed on an existing cable, so no other link or address changed:

| Scanner | Address | Placed on | Switch connects |
|---|---|---|---|
| OUTSIDE-SCANNER | 203.0.113.20/24, gateway 203.0.113.1 | ISP network (Switch1) | ISP-R1 eth1, ISP-TEST-SRV eth0, scanner eth0 |
| INSIDE-SCANNER | 192.168.1.50/24, gateway 192.168.1.1 | Link between FW-HQ and HQ-R1 (Switch2) | FW-HQ eth0, HQ-R1 eth4, scanner eth0 |

Each scanner sets its address with `sh /root/scanner.sh`, which must be run after a restart. Before scanning, the firewall and servers were re-started with `sh /root/fw.sh` on FW-HQ and `sh /root/init.sh` on DMZ-SRV1, as for the other tests.

The updated project is saved as `../02-GNS3/enterprise-wan-mini.gns3` and described in `../02-GNS3/GNS3-Implementation.md`.

## Test 1: scan from outside

From OUTSIDE-SCANNER against the published address, with a capture on the FW-HQ eth1 to ISP-R1 link:

```
nmap -p 22,53,80,443,3389,8080 198.51.100.3
```

| Port | State |
|---|---|
| 80 | open |
| 22, 53, 443, 3389, 8080 | filtered |

Scan time 1.25 s. Screenshot: `nmap-02-outside-scan-wireshark.png` (all packets, including ARP).

What the capture shows:

| Packets | What happened |
|---|---|
| 1 to 4 | Host discovery probes: ICMP echo, TCP SYN to 443, TCP ACK to 80, ICMP timestamp. |
| 5 | The only reply: a RST from port 80 to the ACK probe. This is why Nmap reported the host as up although ping gets no response. |
| 6, 8, 10 | Port 80: SYN, SYN-ACK from the server, then a RST from the scanner. Nmap does not complete the handshake (a TCP SYN scan). |
| 7, 9, 11 to 13 | SYNs to 8080, 443, 22, 3389 and 53, with no reply. |
| 14 to 18 | The same five SYNs sent again about 1.1 s later, still with no reply. Nmap then reports them as filtered. |

## Test 2: scan from inside

From INSIDE-SCANNER against the DMZ server itself, with a capture on the FW-HQ eth2 to DMZ-SRV1 link:

```
nmap -p 22,53,80,443,3389,8080 172.16.10.10
```

| Port | State |
|---|---|
| 80 | open |
| 22, 53, 443, 3389, 8080 | closed |

Scan time 0.04 s. Screenshot: `nmap-03-inside-scan-wireshark.png` (filter `!arp`).

What the capture shows:

| Packets | What happened |
|---|---|
| 1, 5 and 4, 8 | The ICMP echo and the ICMP timestamp request are both answered. |
| 9 to 15 | One SYN to each of the six ports. |
| 10, 16, 18, 19, 20 | Five RST, ACK replies from 172.16.10.10, one per closed port. |
| 17, 21 | Port 80: SYN-ACK, then a RST from the scanner. |

There are no retries, because every port answered at once.

## Comparison

| Same six ports, same server | From outside (to 198.51.100.3) | From inside (to 172.16.10.10) |
|---|---|---|
| Port 80 | open | open |
| 22, 53, 443, 3389, 8080 | filtered | closed |
| Scan time | 1.25 s | 0.04 s |
| ICMP echo and timestamp | no reply | answered |

Closed means the server answered with a reset, because nothing listens on the port and nothing stopped the probe. Filtered means nothing answered, which is what a firewall drop produces. The outside scan took longer because Nmap retried the silent ports before giving up.

The result matches the firewall policy: from the outside only TCP 80 to the DMZ server gets through. The `09-Wireshark/` captures separately show, from the DMZ side, that port 8080 probes and pings sent from the outside never arrive at the DMZ server.

## Test 3: detection in Wazuh

The Wazuh VM was started (manager active; rule 100100 count in that day's `alerts.log` was 0), then the outside scan from Test 1 was run again. FW-HQ logs every packet its forward chain drops, and rule 100100 (level 7, "FW-HQ firewall dropped a packet") turns each log line into an alert; see `../05-Cybersecurity/SIEM-Design.md`.

Result: 13 new rule 100100 alerts, listed in `wazuh-detection-of-outside-scan.txt`.

Screenshots: `nmap-04-wazuh-alerts.png` (the Wazuh Events view filtered to rule 100100, showing 13 hits) and `nmap-05-wazuh-alert-details.png` (the details of one alert, with the dropped packet from FW-HQ in the full log).

| Alerts | Dropped packets |
|---|---|
| 3 | Host discovery probes: ICMP echo, ICMP timestamp request, SYN to 443 |
| 5 | First round of SYNs to ports 53, 3389, 443, 22 and 8080 |
| 5 | The same five SYNs retried about 1.1 s later |

There are no alerts for the port 80 probes, because the firewall accepts them. The 13 matches the number of non-port-80 probes in the Test 1 capture (3 + 5 + 5). Every alert shows the translated destination 172.16.10.10, because the firewall logs the packet after NAT.

A first count with the plain pattern `Rule: 100100` returned 15. Wazuh also alerts on `sudo` commands run on the VM, and two lines of one such alert quoted the grep command itself. A pattern that cannot match its own command text (`Rule: 10010[0] (level 7)`) gave the real count of 13.

## Notes and limits

- Only six TCP ports were scanned, on one host. UDP, service and version detection, and full port ranges were not tested.
- The outside capture shows "Dropped: 1" in Wireshark's status bar, meaning the capture missed one packet; which one is unknown. Every expected probe and reply appears in the list, so the result does not depend on it. The inside capture shows "Dropped: 0".
- The inside scanner sits on the link between HQ-R1 and FW-HQ, on the firewall's inside interface, not on a user VLAN.
- Nmap printed a warning that no DNS servers are available; this is expected in the isolated lab and does not affect the scan.
- The inside scan was not run with Wazuh on, so no claim is made about alerts from it. The firewall allows inside to DMZ traffic, so none is expected.
- Timestamps inside the alert lines are UTC (FW-HQ), while Wazuh records IST; the two differ by 5 hours 30 minutes.
