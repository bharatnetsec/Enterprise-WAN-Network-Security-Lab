# Packet Tracer Test Report

Only tests that have a screenshot are listed. Screenshots are in `Screenshots/`.

| # | Test | Expected | Result | Evidence |
|---|---|---|---|---|
| 1 | HQ-PC1 to HQ servers (10.10.20.10) | Reply | Pass | `03-intervlan-ping` |
| 2 | HQ-R1 OSPF neighbours | 3 neighbours | Pass | `04-ospf-neighbors` |
| 3 | HQ to Branch 1 and Branch 2; Branch 1 to Branch 2 | Reply | Pass | `06-wan-pings-1`, `-2` |
| 4 | HQ-PC1, BR1-PC1, BR2-PC1 browse http://203.0.113.10 | Page loads | Pass | `13-browser-isp`, `-2`, `-3` |
| 5 | ISP-TEST-SRV browses http://198.51.100.3 (DMZ-SRV1 published) | Page loads | Pass | `14-outside-to-dmz` |
| 6 | ISP-TEST-SRV pings 198.51.100.3 | Blocked (only TCP 80 allowed) | Pass: 4/4 timed out | `15-outside-ping-blocked` |
| 7 | ISP-TEST-SRV pings inside host 10.10.10.10 | Blocked | Pass: 100% loss | `16-outside-to-inside-blocked`, `-Route`, `-Simulation` |
| 8 | DMZ-SRV1 pings inside host 10.10.10.10 | Blocked | Pass: 100% loss | `17-dmz-to-inside-blocked` |
| 9 | HTTP before and after enabling inspection | Fails, then works | Pass | `18-http-before-after-Before`, `-After`, `-After-1` |

## Notes on test 7

Return traffic cannot reach the inside by routing alone, so a temporary static route (`10.10.10.0/24 via 198.51.100.1`) was added on ISP-R1 to make the test fair. The Route screenshot shows it. The Simulation screenshot shows the ICMP packet failing at FW-HQ, so the firewall, not missing routing, is what blocks it.

The route was temporary and was removed after the test (`no ip route 10.10.10.0 255.255.255.0 198.51.100.1`), so the saved topology has no route from ISP-R1 to the inside networks. There is no screenshot of the removal.

## Notes on test 9

Before: HQ-PC1's browser shows "Request Timeout" although ping works. After `service-policy global_policy global` is applied, the page loads.

## Not tested

- Branch 2 to DMZ and other combinations beyond those above.
- Failover, link failure, performance.
- Hit counters: `show nat` and `show access-list` captures show zero hits, so they are not used as evidence of traffic.
