# Troubleshooting Log (Packet Tracer and GNS3)

SIEM problems are in `SIEM-Troubleshooting-Log.md`.

## Packet Tracer

1. **HTTP timed out while ping worked.** No inspection policy, so return TCP was dropped. Fix: `inspect icmp`, `inspect http`, `inspect dns` in the global policy.
2. **ACL had no effect.** It was not bound to an interface. Fix: `access-group OUTSIDE-IN in interface outside`.
3. **Pings from the firewall itself failed.** Not a link fault; the ASA's own ping behaviour. Tested from hosts instead.
4. **Diagnostic ACL left behind.** `clear configure access-list` was unsupported; removed with `no access-list`.
5. **Branch hosts had no internet.** No default route and no NAT. Fix: `default-information originate` on HQ-R1 and NAT objects for 10.20.10.0/24 and 10.30.10.0/24.
6. **Service-specific static NAT rejected.** The /30 outside link had no spare address. Fix: widen to /29 and use `nat (dmz,outside) static 198.51.100.3`.
7. **Misspelled NAT object.** Object `DMZ-SR1` had 198.52.100.3 and an extra `DMZ-WEB` object. Fix: delete both and recreate correctly.
8. **Identical default web pages.** Could not tell servers apart. Fix: custom page text on each server.

## GNS3

9. **Untitled project warning.** Save the project with a name first.
10. **Router config lost on restart.** Persist `/etc/frr` and run `write memory`.
11. **FRR console behaviours.** Use `vtysh` style commands (`show run`, `conf t`); `clear` alone is incomplete.
12. **Wrong image.** Template used `alpine:latest`; rebuilt as `lab/alpine-net:latest`.
13. **Empty Environment box.** Set `TERM=xterm`.
14. **nginx console not a shell.** Start nginx in background, then `/bin/sh`.
15. **Edit-config network settings not applied.** Use a script `/root/init.sh` for addresses and routes.
16. **Firewall does not answer pings from the DMZ.** By design (input chain only accepts eth0).
17. **Firewall lost config after restart.** Run `sh /root/fw.sh` after every start.

## Lessons

- Stateful inspection is needed even for simple outbound web access on the ASA.
- Container labs do not keep runtime config; persist files and keep start scripts.
- Test through simulation or hosts, not from the firewall itself.
