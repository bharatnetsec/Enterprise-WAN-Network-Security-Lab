#!/bin/sh
ip addr replace 192.168.1.1/24 dev eth0
ip addr replace 198.51.100.1/29 dev eth1
ip addr replace 198.51.100.3/29 dev eth1
ip addr replace 172.16.10.1/24 dev eth2
ip addr replace 192.168.74.20/24 dev eth3
ip link set eth0 up
ip link set eth1 up
ip link set eth2 up
ip link set eth3 up
sysctl -w net.ipv4.ip_forward=1
ip route replace default via 198.51.100.2
for n in 10.10.10.0/24 10.10.20.0/24 10.10.30.0/24 10.20.10.0/24; do
  ip route replace $n via 192.168.1.2
done
nft -f /root/fw.nft
nohup sh /root/fwlog.sh >/dev/null 2>&1 &
