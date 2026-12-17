#!/usr/bin/env bash
# Blocks all non-private traffic from a kind node, to simulate an air gap.
# Usage: scripts/cut-network.sh NODE_CONTAINER
set -euo pipefail
node=$1

reach() { docker exec "$node" curl -sS -o /dev/null --max-time 10 https://ghcr.io/v2/; }

reach || { echo "FAIL: node had no internet before the cut, so the test proves nothing"; exit 1; }

docker exec "$node" sh -ec '
  iptables -N AIRGAP
  for net in 127.0.0.0/8 10.0.0.0/8 172.16.0.0/12 192.168.0.0/16; do
    iptables -A AIRGAP -d "$net" -j RETURN
  done
  iptables -A AIRGAP -j REJECT
  iptables -I OUTPUT -j AIRGAP
  iptables -I FORWARD -j AIRGAP
  ip6tables -N AIRGAP
  for net in ::1/128 fc00::/7 fe80::/10 ff00::/8; do
    ip6tables -A AIRGAP -d "$net" -j RETURN
  done
  ip6tables -A AIRGAP -j REJECT
  ip6tables -I OUTPUT -j AIRGAP
  ip6tables -I FORWARD -j AIRGAP
'

if reach; then echo "FAIL: node can still reach the internet"; exit 1; fi
echo "PASS: node $node is cut off from the internet"
