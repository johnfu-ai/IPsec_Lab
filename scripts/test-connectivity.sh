#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="/home/john/IPsec_Lab"
CLIENT_VICI="unix://${LAB_DIR}/run/client/charon.vici"
SERVER_VICI="unix://${LAB_DIR}/run/server/charon.vici"
NS_CLIENT="ipsec-client"
NS_SERVER="ipsec-server"

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root. Use: sudo $0"
    exit 1
fi

echo "=== Checking SA status ==="
echo "--- Client ---"
swanctl --socket "${CLIENT_VICI}" --list-sas 2>&1
echo "--- Server ---"
swanctl --socket "${SERVER_VICI}" --list-sas 2>&1

echo ""
echo "=== Testing connectivity (transport mode) ==="
echo "Pinging from client to server (should go through ESP transport SA)..."
ip netns exec ${NS_CLIENT} ping -c 3 10.10.0.20

echo ""
echo "=== XFRM state (client) ==="
ip netns exec ${NS_CLIENT} ip xfrm state

echo ""
echo "=== XFRM policies (client) ==="
ip netns exec ${NS_CLIENT} ip xfrm policy

echo ""
echo "=== XFRM state (server) ==="
ip netns exec ${NS_SERVER} ip xfrm state

echo ""
echo "=== XFRM policies (server) ==="
ip netns exec ${NS_SERVER} ip xfrm policy

echo ""
echo "=== Checking charon logs for errors ==="
echo "--- Client log (last 10 lines) ---"
tail -10 "${LAB_DIR}/logs/client-charon.log" 2>/dev/null || echo "No client log found"
echo "--- Server log (last 10 lines) ---"
tail -10 "${LAB_DIR}/logs/server-charon.log" 2>/dev/null || echo "No server log found"
