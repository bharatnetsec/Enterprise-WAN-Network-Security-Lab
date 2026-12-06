# GNS3 + FRRouting Implementation

A smaller recreation of the Packet Tracer design. Project name: `enterprise-wan-mini`. Screenshots: `Screenshots/`.

## Environment

GNS3 2.2.61, GNS3 VM 0.21.0 in VMware Workstation, 4 GB RAM, KVM unavailable (Docker and built-in nodes only). Screenshots: `01-gns3-topology`, `02-gns3-vm-info`.

## Nodes

| Node | Type | Role |
|---|---|---|
| HQ-R1, BR1-R1, ISP-R1 | FRRDocker (FRR 10.3) | Routers |
| FW-HQ | AlpineNet | Firewall (nftables) |
| ISP-TEST-SRV, DMZ-SRV1 | NginxWeb | Web servers |
| HQ-PC1, BR1-PC1 | AlpineNet | Clients |
| HQ-SRV, HQ-MGMT | VPCS | Placeholders |
| HQ-SW1 | Built-in Ethernet switch | VLAN access ports |
| Switch1, Switch2 | Built-in Ethernet switch | Added for the Nmap scanners (see below) |
| OUTSIDE-SCANNER, INSIDE-SCANNER | AlpineNmap | Nmap scanner nodes (added later) |

FW-HQ also has eth3 on the management network (192.168.74.20/24) for sending logs to Wazuh. See `../05-Cybersecurity/SIEM-Design.md`.

## Docker images and templates

Screenshots: `03-docker-templates`, `04-docker-images-build`

```
FROM alpine:latest
RUN apk add --no-cache nftables iproute2 iputils tcpdump curl
CMD ["/bin/sh"]
```
Built with `docker build -t lab/alpine-net .`; `docker pull nginx:alpine`.

| Template | Image | Adapters | Notes |
|---|---|---|---|
| FRRDocker | gns3/frr:latest | 8 | Persistent `/etc/frr`; env `FRR_PROFILE=full`, `TERM=xterm` |
| AlpineNet | lab/alpine-net:latest | 4 | Start command `/bin/sh`; persistent `/root`; env `TERM=xterm` |
| NginxWeb | nginx:alpine | 1 | nginx started in background, then shell; persistent `/usr/share/nginx/html` and `/root` |

## Switch ports

Screenshot: `05-switch-vlan-ports`. HQ-SW1 ports: 1 = VLAN 10; 2, 3 = VLAN 20; 4, 5 = VLAN 30; 6, 7 = VLAN 1 (all access). Ports are access only (no trunk, no L3 switch).

## Addressing

| Host | Address | Gateway |
|---|---|---|
| HQ-PC1 | 10.10.10.10/24 | 10.10.10.1 |
| BR1-PC1 | 10.20.10.10/24 | 10.20.10.1 |
| DMZ-SRV1 | 172.16.10.10/24 | 172.16.10.1 |
| ISP-TEST-SRV | 203.0.113.10/24 | 203.0.113.1 |
| OUTSIDE-SCANNER | 203.0.113.20/24 | 203.0.113.1 |
| INSIDE-SCANNER | 192.168.1.50/24 | 192.168.1.1 |

Routers: HQ-R1 eth0 10.255.2.1/30 (to BR1-R1), eth1-3 10.10.10/20/30.1/24 (OSPF passive), eth4 192.168.1.2/24, default via 192.168.1.1, router-id 1.1.1.1, `default-information originate`. BR1-R1 eth0 10.255.2.2/30, eth1 10.20.10.1/24, router-id 2.2.2.2. ISP-R1 eth0 198.51.100.2/29, eth1 203.0.113.1/24, no 10.x routes. Screenshots: `06-routers-ospf-1`, `-2`.

## Firewall

Current files: `../04-Network-Security/fw-hq/` (`fw.sh`, `fw.nft`, `fwlog.sh`). Screenshots: `08-fw-config-1`, `-2`.

| ASA concept | nftables equivalent |
|---|---|
| Interface naming | eth0 inside, eth1 outside, eth2 DMZ |
| Dynamic PAT | postrouting `snat to 198.51.100.1` on eth1 |
| Static NAT | prerouting `dnat` 198.51.100.3 to 172.16.10.10 |
| Security levels | forward policy drop; inside to outside and DMZ allowed; outside to DMZ only tcp 80 to 172.16.10.10 |
| Inspection | `ct state established,related accept` |

## Persistence

Routers: save with `write memory` (stored in `/etc/frr`). Firewall and servers: scripts in `/root`. After a restart run `sh /root/fw.sh` on FW-HQ and `sh /root/init.sh` on the servers. Screenshots: `14-restart*`, `15-persistence*`.

## Startup order

1. Start the GNS3 VM, then GNS3. 2. Start all nodes. 3. Run the scripts above. 4. Check `show ip ospf neighbor` on HQ-R1.

## Verification

| Test | Result | Screenshot |
|---|---|---|
| HQ-PC1 to gateway and VLAN 20/30 hosts, Branch 1 | Replies | `07-hq-pings` |
| HQ-PC1 and BR1-PC1 curl ISP-TEST-SRV and DMZ-SRV1 | Pages returned; pings reply | `09-client-curl-1`, `-2` |
| Source addresses in server logs | ISP-TEST-SRV sees 198.51.100.1; DMZ-SRV1 sees 10.10.10.10 and 10.20.10.10 | `10-nat-evidence-1`, `-2` |
| ISP-TEST-SRV to 198.51.100.3 | Web page returned (static NAT); ping gets no reply | `11-outside-to-dmz` |
| ISP-TEST-SRV to 10.10.10.10 with temporary route on ISP-R1 | 100% loss | `12-outside-route-test-1`, `-2` |
| DMZ-SRV1 to inside, to ISP-TEST-SRV | Blocked | `13-dmz-blocked` |
| After restart | Services recover with scripts | `14-restart*`, `15-persistence*` |

## Nmap scanners (added later)

Two scanner nodes were added for the Nmap project (`../10-Nmap/Nmap-Port-Scanning.md`). The template `AlpineNmap` uses the image `lab/alpine-nmap`, built in the GNS3 VM from `lab/alpine-net` plus Nmap (1 adapter, start command `/bin/sh`, persistent `/root`). Each scanner sets its address with `sh /root/scanner.sh`.

Each switch was placed on an existing cable, so no other link or address changed:

| Switch | Connects | Replaced the cable |
|---|---|---|
| Switch1 | ISP-R1 eth1, ISP-TEST-SRV eth0, OUTSIDE-SCANNER eth0 | ISP-R1 eth1 to ISP-TEST-SRV eth0 |
| Switch2 | FW-HQ eth0, HQ-R1 eth4, INSIDE-SCANNER eth0 | FW-HQ eth0 to HQ-R1 eth4 |

The saved project `enterprise-wan-mini.gns3` in this folder includes these four nodes.

## Differences from Packet Tracer

- nftables instead of an ASA; DMZ cannot start outbound connections; the firewall does not answer pings from the DMZ.
- Access ports only; Branch 2 is not built.
- The temporary ISP-R1 route used in the outside test was removed afterwards, so ISP-R1 has no routes to the 10.x networks (no screenshot of the removal).
