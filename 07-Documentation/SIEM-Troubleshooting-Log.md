# SIEM Troubleshooting Log

Problems met while building the Wazuh SIEM on 3 and 4 December 2026, in roughly the order they happened. Each entry gives the symptom, the cause, the fix and what to remember.

## 1. OVA download failed with HTTP 403 and an empty checksum

- **Symptom:** `Invoke-WebRequest` returned 403 and `Get-FileHash` gave an empty result.
- **Cause:** the command was pasted across two lines in PowerShell, so the URL was split and the request was malformed.
- **Fix:** retyped the command with `-Uri` and `-OutFile` on one line. The SHA-512 then matched the published value (`True`).
- **Lesson:** always verify the downloaded file against the published checksum before importing it.

## 2. Lost the Wazuh VM login after changing the password

- **Symptom:** the new password was not recorded and the login stopped working.
- **Fix:** reverted to the clean snapshot taken before hardening and repeated the changes, this time saving each password in a password manager before applying it.
- **Lesson:** take a snapshot before hardening, and store a credential before it is set, not after.

## 3. Host memory at 97%

- **Symptom:** Task Manager showed 97% memory use with Wazuh at 6 GB and the GNS3 VM starting.
- **Fix:** shut Wazuh down while building the GNS3 topology, then lowered the Wazuh VM to 4 GB and added a 2 GB swap file (`/swapfile`, registered in `/etc/fstab`).
- **Lesson:** on a 16 GB laptop the SIEM and the lab compete for memory. 4 GB plus swap worked for this lab.

## 4. Third GNS3 VM adapter created as NAT

- **Symptom:** the new adapter did not sit on the Host-only network.
- **Fix:** changed its network type to Host-only in VMware.
- **Lesson:** check the adapter type when adding one, because the default is not Host-only.

## 5. FW-HQ had no `eth3`

- **Symptom:** `fw.sh` printed "Cannot find device eth3" and `ip -br link` showed only three interfaces.
- **Cause:** the FW-HQ template had 3 adapters, and a container only gets interfaces for adapters that exist and are cabled. GNS3 also refuses to change the adapter count while links exist.
- **Fix:** deleted FW-HQ's links, set the adapter count to 4, and redrew the cables, including the new one to the Cloud node.
- **Lesson:** plan the adapter count of a node before cabling it.

## 6. Dashboard showed no alerts although events were arriving

- **Symptom:** the dashboard time range showed nothing, but alerts existed in `alerts.log`.
- **Cause:** the Wazuh VM clock was about 5.5 hours ahead of UTC, so events were stamped in the "future" relative to the dashboard's range.
- **Fix:** set the timezone to Asia/Kolkata and told the VM that its hardware clock is local time, then rebooted.
- **Remaining effect:** the FW-HQ container keeps UTC, so timestamps inside a forwarded log line are 5 h 30 min behind the Wazuh header. This is documented as a limitation.
- **Lesson:** when a SIEM shows nothing, check the clock before the rules.

## 7. `wazuh-manager` failed to start under systemd

- **Symptom:** `systemctl` reported the service as activating, then failed, although its daemons were running.
- **Cause:** the manager waits for the indexer, which starts slowly on a 4 GB VM, and systemd gave up at its default timeout.
- **Fix:** a drop-in at `/etc/systemd/system/wazuh-manager.service.d/timeout.conf` with `TimeoutStartSec=300`.
- **Status:** not yet proven by a cold boot of the VM.

## 8. First test alert never appeared (rule 4100 trap)

- **Symptom:** a hand-sent test line reached the manager but produced no alert.
- **Cause:** the line used `kernel` as the program name. Wazuh's built-in decoder and rule 4100 (level 0, no alert) claimed it before the custom rule could.
- **Fix:** forward with a different tag, `fw-hq`, and keep `FW-DROP` in the message body. `wazuh-logtest` then showed rule 100100, level 7, "Alert to be generated".
- **Lesson:** `<match>` only searches the message after the header is split off, and a level 0 rule can silently swallow a log.

## 9. Blank `FW-DROP:` alert

- **Symptom:** one alert with nothing after `FW-DROP:`.
- **Cause:** it appeared when an old capture process was killed and an empty line was sent through `logger`.
- **Fix:** `fwlog.sh` now skips empty lines (`[ -z "$line" ] && continue`).
- **Status:** later tests showed no blank alerts, which is consistent with the guard working, but this was not isolated and tested on its own.

## 10. Searches matched their own `sudo` commands

- **Symptom:** counting rule 100100 alerts with `grep` returned inflated numbers.
- **Cause:** running `sudo grep` is itself logged and alerted, and the command line contains the search text.
- **Fix:** wrote the pattern with a bracket, for example `Rule: 1001[0]0`, which matches the alert but not the command text that contains the brackets.
- **Lesson:** a monitoring system also monitors you.

## 11. BusyBox `ping` shows no ICMP error messages

- **Symptom:** a blocked ping simply timed out, with no "unreachable" message.
- **Cause:** BusyBox `ping` does not print ICMP errors. The packets were being dropped by FW-HQ, and the alert counts confirmed it.
- **Lesson:** use the SIEM alert count, not the ping output, as proof of a drop.
