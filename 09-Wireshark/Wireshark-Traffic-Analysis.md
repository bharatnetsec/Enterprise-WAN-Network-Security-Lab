# Wireshark Traffic Analysis

Packet captures taken in the GNS3 lab (`enterprise-wan-mini`) to check, at packet level, what the FW-HQ firewall allows, translates and drops. Wireshark was started from GNS3 (right-click a link, Start capture). The Wazuh VM was off for these tests.

Screenshots are in `Screenshots/`.

## Capture points

| Link | Where it sits |
|---|---|
| FW-HQ eth2 to DMZ-SRV1 | DMZ side of the firewall |
| FW-HQ eth1 to ISP-R1 | Outside side of the firewall |

## Test 1: inside client to DMZ server (allowed)

Capture on the DMZ link. From HQ-PC1 (10.10.10.10): `ping -c 3 172.16.10.10`, then `curl http://172.16.10.10`. Display filter `!arp`. Screenshot: `wireshark-01-icmp-tcp-http-inside-to-dmz.png`.

| Packets | What the capture shows |
|---|---|
| 1 to 6 | Three ICMP echo requests, each answered. Requests show TTL 62 and replies TTL 64: the request crossed two routers (HQ-R1 and FW-HQ), and the server's reply starts at 64. |
| 7 to 10 | ARP between FW-HQ and DMZ-SRV1 resolving each other's MAC addresses before TCP starts. |
| 11 to 13 | TCP three-way handshake (SYN, SYN-ACK, ACK). |
| 14 to 19 | HTTP `GET /` and the reply. The server sends 237 bytes of response headers, then a short body; the client acknowledges each (`Ack=238`, then `Ack=264`). |
| 20 to 22 | Connection teardown (FIN-ACK from each side, then ACK). |

The source address stays 10.10.10.10, so traffic from inside to the DMZ is not NAT-translated, which matches the nginx log evidence in the GNS3 tests.

## Test 2: outside probes (allowed versus blocked)

Capture on the outside link. From ISP-TEST-SRV (203.0.113.10) against the published DMZ address 198.51.100.3. Display filter `!arp`. Screenshot: `wireshark-02-outside-allowed-vs-blocked.png`.

| Probe | What the capture shows |
|---|---|
| `curl http://198.51.100.3` (TCP 80) | Full handshake, `GET /`, `200 OK` and teardown in under 10 ms. |
| `curl -m 5 http://198.51.100.3:8080` (TCP 8080) | One SYN and four retransmissions about one second apart. No SYN-ACK and no RST. The retries stop at the 5 second curl timeout. |
| `ping -c 3 -W 1 198.51.100.3` | Three echo requests (TTL 63) with no replies; Wireshark flags each "no response found". |

Silence rather than a reset is what a firewall drop looks like. A closed port on a reachable host would have answered with an RST.

## Test 3: the same probes seen from the DMZ side

Capture on the DMZ link while repeating the three probes from Test 2. Display filter `!arp`. Screenshot: `wireshark-03-dmz-side-only-port-80.png`.

Only the port 80 request appears. No port 8080 packets and no ICMP arrive.

## Combined result

| Probe from ISP-TEST-SRV | Outside link (eth1) | DMZ link (eth2) | Conclusion |
|---|---|---|---|
| TCP 80 | Full exchange, destination 198.51.100.3 | Full exchange, destination 172.16.10.10 | Allowed; destination NAT-translated, source unchanged |
| TCP 8080 | SYN plus 4 retransmissions, no reply | Nothing | Dropped at the firewall |
| Ping | 3 requests, no replies | Nothing | Dropped at the firewall |

The same probes were seen arriving on the outside link and never appearing on the DMZ link, so the firewall is where they are dropped.

## Capture files

| File | Capture |
|---|---|
| `inside-to-dmz.pcapng` | Test 1, DMZ link |
| `outside-allowed-vs-blocked.pcapng` | Test 2, outside link |
| `dmz-side-blocked-not-forwarded.pcapng` | Test 3, DMZ link |

Open them in Wireshark to check the results above.

## Notes and limits

- The Test 3 capture shows "Dropped: 1" in Wireshark's status bar, meaning the capture itself missed one packet; which packet is unknown. It does not change the result: a forwarded port 8080 probe would have produced five SYN packets and forwarded pings three more, and one missed packet cannot account for that.

- The captures show that traffic was dropped and where; they do not show which rule dropped it. The firewall rules are in `../04-Network-Security/fw-hq/fw.nft`.
- The SYN retransmissions were about one second apart, not doubling. The cause was not investigated, so none is claimed here.
- Only TCP 80, TCP 8080 and ICMP were tested. DNS and HTTPS were not captured in this lab.
- Filters used: `ip.addr == 10.10.10.10`, `!arp`, `icmp`, `tcp.port == 8080`.
