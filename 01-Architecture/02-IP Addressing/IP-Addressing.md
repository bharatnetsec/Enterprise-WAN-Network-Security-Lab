# IP Addressing

## Subnets

| Network | Purpose |
|---|---|
| 10.10.10.0/24 | HQ users (VLAN 10) |
| 10.10.20.0/24 | HQ servers (VLAN 20) |
| 10.10.30.0/24 | HQ security / management (VLAN 30) |
| 10.20.10.0/24 | Branch 1 users |
| 10.30.10.0/24 | Branch 2 users |
| 192.168.1.0/24 | HQ-R1 to FW-HQ (inside) |
| 172.16.10.0/24 | DMZ |
| 198.51.100.0/29 | FW-HQ to ISP-R1 (outside) |
| 203.0.113.0/24 | ISP test network |
| 192.168.74.0/24 | SIEM management (GNS3 only) |

## WAN and core links

| Link | Network |
|---|---|
| HQ-R1 to HQ-L3SW | 10.255.1.0/30 (HQ-L3SW .1, HQ-R1 .2) |
| Branch 1 uplink | 10.255.1.4/30 |
| Branch 2 uplink | 10.255.1.8/30 |
| HQ-R1 to BR1-R1 | 10.255.2.0/30 (HQ-R1 .1, BR1-R1 .2) |
| HQ-R1 to BR2-R1 | 10.255.2.4/30 (HQ-R1 .5, BR2-R1 .6) |

## Key devices

| Device | Address |
|---|---|
| FW-HQ inside / outside / DMZ | 192.168.1.1, 198.51.100.1, 172.16.10.1 |
| FW-HQ published DMZ address | 198.51.100.3 |
| HQ-R1 (toward firewall) | 192.168.1.2 |
| ISP-R1 | 198.51.100.2, 203.0.113.1 |
| DMZ-SRV1 | 172.16.10.10 |
| ISP-TEST-SRV | 203.0.113.10 |
| HQ-PC1 / BR1-PC1 | 10.10.10.10 / 10.20.10.10 |
| Wazuh / FW-HQ eth3 / GNS3 VM | 192.168.74.10 / .20 / .128 |

Addresses for HQ-L3SW SVIs: Vlan10 10.10.10.1, Vlan20 10.10.20.1, Vlan30 10.10.30.1.
