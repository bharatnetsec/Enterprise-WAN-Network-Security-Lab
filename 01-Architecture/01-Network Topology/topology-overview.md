## Enterprise WAN and Network Security Lab

## 1. Project Overview

An enterprise-style network with a headquarters, two branch offices, a DMZ, an ISP and a firewall, built three ways:

1. **Cisco Packet Tracer**: the full design (HQ, Branch 1, Branch 2, ASA 5505 firewall, DMZ, ISP).
2. **GNS3 + FRRouting**: a smaller recreation using Docker containers, with an nftables firewall.
3. **Wazuh SIEM**: collects firewall drop logs from the GNS3 firewall.

Implementation details are in `03-Packet-Tracer/`, `02-GNS3/` and `05-Cybersecurity/`. Results come only from tests that were run and screenshotted.

## 2. Project Goals and Outcome

| Goal | Outcome |
|---|---|
| Connect multiple branch locations | Done: HQ, Branch 1 and Branch 2 in Packet Tracer; HQ and Branch 1 in GNS3 |
| Routing and switching | Done: static plus OSPF; HQ VLANs 10/20/30 with inter-VLAN routing |
| Dynamic routing | OSPF done. BGP was not implemented (see note below) |
| VLANs | Done |
| Site-to-site VPN | Not implemented (see note below) |
| Firewall policy | Done: inside, outside and DMZ with NAT and a published DMZ server |
| Monitoring and event detection | Done: Wazuh receives FW-HQ drops as rule 100100 |
| Controlled testing | Done, with limits (see README) |

**Why BGP and VPN were not built:** laptop limitations. The whole lab (Packet Tracer, the GNS3 VM, the Wazuh VM and Windows) runs on one laptop. The GNS3 VM is limited to 4 GB of RAM and has no KVM acceleration, so only a small topology can run alongside Wazuh. The lab was therefore scoped to firewall policy, NAT, the DMZ and SIEM monitoring. OSPF covers the internal routing and the ISP side uses static routes. BGP and a site-to-site VPN remain possible future additions on better hardware.

## 3. Components

| Component | Purpose |
|---|---|
| Cisco Packet Tracer | Full enterprise design with ASA firewall |
| GNS3 and GNS3 VM (VMware Workstation) | Container-based recreation |
| FRRouting (Docker) | HQ-R1, BR1-R1, ISP-R1 |
| Alpine container with nftables | FW-HQ firewall and clients |
| nginx containers | DMZ-SRV1 and ISP-TEST-SRV |
| Wazuh 4.14.11 (OVA) | SIEM |

## 4. Network Design

- **HQ:** users 10.10.10.0/24, servers 10.10.20.0/24, management 10.10.30.0/24, routed by HQ-R1; FW-HQ sits between HQ-R1 (192.168.1.0/24) and the ISP.
- **Branches:** Branch 1 10.20.10.0/24, Branch 2 10.30.10.0/24, connected to HQ over point-to-point WAN links (10.255.x.x /30).
- **DMZ:** 172.16.10.0/24; DMZ-SRV1 is published on 198.51.100.3, TCP 80 only.
- **Outside:** 198.51.100.0/29 to ISP-R1, with a test server on 203.0.113.0/24.
- **SIEM management network (GNS3 only):** 192.168.74.0/24: Wazuh 192.168.74.10, FW-HQ eth3 192.168.74.20, GNS3 VM 192.168.74.128. FW-HQ sends dropped-packet logs to Wazuh over syslog (UDP 514).

## 5. What was done

1. Built and tested the Packet Tracer design.
2. Rebuilt it in GNS3 with FRR and nftables.
3. Added the Wazuh SIEM and a custom rule for firewall drops.
4. Recorded configs, tests, screenshots and troubleshooting.

## 6. Current Project Status

Status: lab built and tested; documentation complete.

Open items are listed in the repository README (cold-boot test of the Wazuh manager timeout; default internal Wazuh passwords unchanged).
