#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="/home/john/IPsec_Lab"
CLIENT_VICI="unix://${LAB_DIR}/run/client/charon.vici"
SERVER_VICI="unix://${LAB_DIR}/run/server/charon.vici"

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root. Use: sudo $0"
    exit 1
fi

if [ ! -S "${LAB_DIR}/run/client/charon.vici" ]; then
    echo "ERROR: Client VICI socket not found. Run sudo scripts/start-ipsec.sh first."
    exit 1
fi

echo "=== Initiating IPsec transport mode tunnel ==="
swanctl --socket "${CLIENT_VICI}" --initiate --child esp-transport 2>&1
echo ""

echo "=== Initiating IPsec tunnel mode tunnel ==="
swanctl --socket "${CLIENT_VICI}" --initiate --child esp-tunnel 2>&1
echo ""

sleep 2

echo "=== Client SA status ==="
swanctl --socket "${CLIENT_VICI}" --list-sas 2>&1

echo ""
echo "=== Server SA status ==="
swanctl --socket "${SERVER_VICI}" --list-sas 2>&1

echo ""
echo "=== XFRM state (client namespace) ==="
ip netns exec ipsec-client ip xfrm state 2>&1 | head -30

echo ""
echo "=== XFRM policies (client namespace) ==="
ip netns exec ipsec-client ip xfrm policy 2>&1 | head -20

echo ""
echo "=== Tunnels initiated ==="
echo "Next: sudo scripts/test-connectivity.sh"
