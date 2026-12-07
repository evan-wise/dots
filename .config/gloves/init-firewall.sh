#!/bin/bash
# Firewall for the Claude Code sandbox: the internet is open, the LAN is not,
# and the docker host is reachable only on the TCP ports in GLOVES_HOST_PORTS
# (e.g. "5432,8000-8100"; empty means none). Only new outbound connections are
# filtered, so replies to connections made into the container still work.
#
# bin/gloves.sh runs this as root from the host. The sandbox user cannot.
set -euo pipefail
# The container's PATH starts with user-writable directories.
export PATH=/usr/sbin:/usr/bin:/sbin:/bin

ports=()
IFS=', ' read -r -a entries <<< "${GLOVES_HOST_PORTS:-}"
for entry in "${entries[@]}"; do
  if [[ ! "$entry" =~ ^[0-9]+(-[0-9]+)?$ ]]; then
    echo "ERROR: invalid port or range in GLOVES_HOST_PORTS: $entry" >&2
    exit 1
  fi
  ports+=("${entry/-/:}")
done

host_ip=$(ip -4 route show default | awk '{print $3; exit}')
if [ -z "$host_ip" ]; then
  echo "ERROR: failed to detect the docker host IP" >&2
  exit 1
fi

# Private, shared (CGNAT/Tailscale), link-local, multicast and reserved ranges.
BLOCKED=(
  0.0.0.0/8 10.0.0.0/8 100.64.0.0/10 169.254.0.0/16 172.16.0.0/12
  192.168.0.0/16 224.0.0.0/4 240.0.0.0/4
)

# The policy stays DROP while the rules are rebuilt, so rerunning this script
# (or a failure part way) never opens a gap.
iptables -P OUTPUT DROP
iptables -F OUTPUT
iptables -A OUTPUT -o lo -j ACCEPT
iptables -A OUTPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# The DNS server is often on the LAN (the router); allow it port 53 only.
for ns in $(awk '$1 == "nameserver" && $2 !~ /:/ {print $2}' /etc/resolv.conf); do
  iptables -A OUTPUT -d "$ns" -p udp --dport 53 -j ACCEPT
  iptables -A OUTPUT -d "$ns" -p tcp --dport 53 -j ACCEPT
done

# Must precede the blocked ranges, which include the host's address.
for port in "${ports[@]}"; do
  iptables -A OUTPUT -d "$host_ip" -p tcp --dport "$port" -j ACCEPT
done

for range in "${BLOCKED[@]}"; do
  iptables -A OUTPUT -d "$range" -j REJECT --reject-with icmp-admin-prohibited
done
iptables -A OUTPUT -j ACCEPT

# LAN hosts can have global IPv6 addresses that no fixed range covers, so block
# new IPv6 connections altogether.
if [ -e /proc/net/if_inet6 ]; then
  ip6tables -P OUTPUT DROP
  ip6tables -F OUTPUT
  ip6tables -A OUTPUT -o lo -j ACCEPT
  ip6tables -A OUTPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
  ip6tables -A OUTPUT -j REJECT
fi
