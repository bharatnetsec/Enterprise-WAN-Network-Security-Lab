# Packet Tracer Implementation

File: `Enterprise-WAN-Network-Security.pkt` (in this folder). Screenshots: `Screenshots/`.

This page describes what was built in Cisco Packet Tracer and which screenshot shows it. Anything not shown in a screenshot is marked **not evidenced**.

## 1. Topology

Screenshot: `01-topology`

| Site | Devices | Notes |
|---|---|---|
| ISP | ISP-R1, ISP-TEST-SRV | ISP-R1 Gig0/0 198.51.100.2 (towards FW-HQ); Gig0/1 203.0.113.1/24; ISP-TEST-SRV 203.0.113.10 |
| HQ edge | FW-HQ (ASA 5505, 8.4(2)), DMZ-SRV1 | Outside 198.51.100.1/29, inside 192.168.1.1/24, DMZ 172.16.10.1/24; DMZ-SRV1 172.16.10.10 |
| HQ core | HQ-R1 (2911), HQ-L3SW (3560-24PS) | HQ-R1 Gig0/0 192.168.1.2 (to FW-HQ), Gig0/1 10.255.1.2 (to HQ-L3SW) |
| Branch 1 | BR1-R1, BR1-L3SW, BR1-PC1/PC2 | Users 10.20.10.0/24 |
| Branch 2 | BR2-R1, BR2-L3SW, BR2-PC1/PC2 | Users 10.30.10.0/24 |

WAN links (from the topology): HQ-R1 to BR1-R1 on 10.255.2.0/30 (Se0/3/0), HQ-R1 to BR2-R1 on 10.255.2.4/30 (Se0/3/1); HQ-L3SW link 10.255.1.0/30; branch uplinks 10.255.1.4/30 and 10.255.1.8/30.

## 2. HQ VLANs and SVIs

Screenshots: `02-hq-vlans-svis-1`, `-2`

HQ-L3SW VLANs: 10 USERS (Fa0/1-2), 20 SERVERS (Fa0/3), 30 SECURITY (Fa0/4), 99 MANAGEMENT. SVIs: Vlan10 10.10.10.1, Vlan20 10.10.20.1, Vlan30 10.10.30.1. Routed uplink Gig0/1 10.255.1.1. Vlan1 is administratively down.

Inter-VLAN routing works: HQ-PC1 reaches 10.10.20.10 (`03-intervlan-ping`).

## 3. OSPF

Screenshots: `04-ospf-neighbors`, `05-branch-routes`

HQ-R1 has three OSPF neighbours: 10.255.1.1 (HQ-L3SW, Gig0/1), 10.255.2.2 (BR1-R1) and 10.255.2.6 (BR2-R1). Its routing table holds OSPF routes to all three HQ VLAN subnets and both branch user subnets, plus a static default route (`S* 0.0.0.0/0 via 192.168.1.1`) towards the firewall.

Branch hosts get a default route because HQ-R1 originates one (`default-information originate`).

## 4. WAN reachability

Screenshots: `06-wan-pings-1`, `-2`

HQ-PC1 reaches 10.20.10.10 and 10.30.10.10; BR1-PC1 reaches 10.30.10.10.

## 5. FW-HQ (ASA 5505)

| Interface | nameif | Security level | Address |
|---|---|---|---|
| Vlan1 | inside | 100 | 192.168.1.1/24 |
| Vlan2 | outside | 0 | 198.51.100.1/29 |
| Vlan3 | dmz | 50 | 172.16.10.1/24 (`no forward interface Vlan1`) |

Screenshots: `07-fw-interfaces`, `11-outside-link-29`

The outside link is a /29 so the firewall can hold a second public address (198.51.100.3) for the DMZ server.

### NAT (object NAT)

Screenshots: `08-fw-nat-objects`, `10-fw-nat-xlate`

- Dynamic PAT to the outside interface for HQ-USERS 10.10.10.0/24, HQ-SERVERS 10.10.20.0/24, HQ-MANAGEMENT 10.10.30.0/24, BRANCH1-users 10.20.10.0/24 and BRANCH2-users 10.30.10.0/24.
- Static NAT: DMZ-SRV1 172.16.10.10 is published as 198.51.100.3 (`nat (dmz,outside) static 198.51.100.3`).

### Inspection

Screenshot: `09-fw-inspection`

Global policy inspects dns, http and icmp (`service-policy global_policy global`). Without this, return traffic for HTTP was dropped (see Troubleshooting Log entry 1).

### Access control

Screenshot: `12-fw-acl-hits`

`OUTSIDE-IN` has one rule: permit tcp any host 172.16.10.10 eq www. It is applied inbound on the outside interface. Everything else from outside is dropped by the default policy.

## 6. Not evidenced

- Switch port-security and device hardening on the Cisco devices: no screenshot.
- Branch L3 switch configuration details: only reachability is shown.
