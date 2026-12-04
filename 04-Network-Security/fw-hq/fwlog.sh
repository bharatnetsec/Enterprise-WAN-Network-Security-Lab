#!/bin/sh
pidof tcpdump >/dev/null && exit 0
pidof syslogd >/dev/null || syslogd -R 192.168.74.10:514
tcpdump -n -l -q -i nflog:1 2>/dev/null | while read line; do
  [ -z "$line" ] && continue
  logger -t fw-hq "FW-DROP: $line"
done
