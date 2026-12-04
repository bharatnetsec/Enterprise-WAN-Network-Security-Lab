# Architecture Decisions

| # | Decision | Reason |
|---|---|---|
| 1 | Build the design in Packet Tracer first, then recreate a smaller version in GNS3 | Packet Tracer gives the full design with an ASA; GNS3 shows real routing and firewall software |
| 2 | nftables on an Alpine container as the GNS3 firewall instead of an ASA | The GNS3 VM has no KVM acceleration and only 4 GB of RAM, so a full firewall appliance was impractical; nftables in a container gives the same policy |
| 3 | Widen the outside link from /30 to /29 | A second public address (198.51.100.3) was needed to publish DMZ-SRV1 with static NAT |
| 4 | Static NAT for the DMZ server limited to TCP 80 by the ACL | Publish only the web service |
| 5 | Global inspection for dns, http and icmp on the ASA | Without it return HTTP traffic was dropped (Troubleshooting Log, entry 1) |
| 6 | OSPF for internal routing; static routes on the ISP side | Enough for the design; BGP and VPN were left out because of laptop limits (see `topology-overview.md`) |
| 7 | Persist router configs in `/etc/frr` and keep firewall and server setup in `/root` scripts | Containers lose runtime config on restart |
| 8 | Use a separate management network (192.168.74.0/24) for log shipping | Keeps SIEM traffic off the lab data path |
| 9 | Send firewall logs with the tag `fw-hq` instead of `kernel` | The `kernel` name matches a built-in Wazuh rule at level 0 that hides the alert (SIEM Troubleshooting Log) |
| 10 | Syslog over UDP 514 from FW-HQ to Wazuh | Simple and enough for a lab; no delivery guarantee |
| 11 | Extend the Wazuh manager start timeout to 300 seconds | The default timeout was too short on this laptop (cold-boot test still to do) |
| 12 | A temporary static route on ISP-R1 for the outside-to-inside test, removed afterwards | Return routing is needed to prove the firewall, not routing, blocks the traffic |
