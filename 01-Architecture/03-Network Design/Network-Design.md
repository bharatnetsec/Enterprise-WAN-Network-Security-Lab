# Network Design

## Zones

| Zone | Networks | Security level (ASA) |
|---|---|---|
| Inside | HQ 10.10.10/20/30.0/24, Branch 1 10.20.10.0/24, Branch 2 10.30.10.0/24, link 192.168.1.0/24 | 100 |
| DMZ | 172.16.10.0/24 (DMZ-SRV1) | 50 |
| Outside | 198.51.100.0/29, ISP 203.0.113.0/24 | 0 |

## Routing

- OSPF area 0 between HQ-L3SW, HQ-R1 and the branch routers. HQ-R1 originates the default route (`default-information originate`) from its static default via the firewall.
- HQ VLANs 10, 20, 30 are routed on HQ-L3SW (SVIs). In GNS3, HQ-R1 routes them directly and the switch only carries access ports.
- The ISP side uses connected and static routes only. ISP-R1 has no routes to the 10.x networks.

## Firewall (FW-HQ)

| From | To | Policy |
|---|---|---|
| Inside | Outside | Allowed, translated by dynamic PAT to the outside interface address |
| Inside | DMZ | Allowed |
| Outside | DMZ-SRV1 | TCP 80 only, to the static address 198.51.100.3 |
| Outside | Inside | Blocked |
| DMZ | Inside, Outside | Blocked |

Packet Tracer uses an ASA 5505 (object NAT, security levels, global inspection for dns, http, icmp). GNS3 uses nftables with the same intent.

## Monitoring (GNS3 only)

FW-HQ logs dropped packets (NFLOG group 1) and forwards them over syslog, UDP 514, on a separate management network (192.168.74.0/24) to Wazuh. A custom rule (100100, level 7) raises an alert for each dropped packet.
