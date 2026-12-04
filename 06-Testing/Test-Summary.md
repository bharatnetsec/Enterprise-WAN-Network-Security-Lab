# Test Summary

All tests across the three parts of the lab. Every result below has a screenshot. Details are in the linked pages.

## Packet Tracer (`../03-Packet-Tracer/Packet-Tracer-Test-Report.md`)

| Test | Expected | Result |
|---|---|---|
| HQ-PC1 to HQ servers (inter-VLAN) | Reply | Pass |
| HQ-R1 OSPF neighbours (HQ-L3SW, BR1-R1, BR2-R1) | 3 FULL | Pass |
| HQ to Branch 1 and 2; Branch 1 to Branch 2 | Reply | Pass |
| HQ, Branch 1, Branch 2 browse the ISP test server | Page loads | Pass |
| Outside to published DMZ server (HTTP) | Page loads | Pass |
| Outside ping to the published DMZ address | Blocked | Pass |
| Outside to inside | Blocked | Pass |
| DMZ to inside | Blocked | Pass |
| HTTP before and after inspection policy | Fails, then works | Pass |

## GNS3 + FRR + nftables (`../02-GNS3/GNS3-Implementation.md`)

| Test | Expected | Result |
|---|---|---|
| HQ-PC1 to gateway, VLAN 20/30 hosts and Branch 1 | Reply | Pass |
| HQ-PC1 and BR1-PC1 reach ISP-TEST-SRV and DMZ-SRV1 (curl, ping) | Reply | Pass |
| NAT: ISP-TEST-SRV sees 198.51.100.1; DMZ-SRV1 sees client addresses | As stated | Pass |
| Outside to 198.51.100.3 (HTTP) | Page loads | Pass |
| Outside to inside (temporary route in place) | Blocked | Pass |
| DMZ to inside and outside | Blocked | Pass |
| Restart and recovery with the saved scripts | Services return | Pass |

## SIEM (`../05-Cybersecurity/SIEM-Design.md`)

| Test | Expected | Result |
|---|---|---|
| Rule 100100 on a hand-typed log line (`wazuh-logtest`) | Level 7 match | Pass |
| DMZ to inside probe | Two new alerts | Pass (10 to 12) |
| Outside probe | Two new alerts | Pass (12 to 14) |
| Dashboard total for rule 100100 | 14 | Pass |

## Not tested

- Cold boot of the Wazuh manager with the extended timeout.
- Branch 2 in GNS3; failover; performance.
