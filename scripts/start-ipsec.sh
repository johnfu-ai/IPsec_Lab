#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="/home/john/IPsec_Lab"
NS_CLIENT="ipsec-client"
NS_SERVER="ipsec-server"

CLIENT_VICI="unix://${LAB_DIR}/run/client/charon.vici"
SERVER_VICI="unix://${LAB_DIR}/run/server/charon.vici"

CLIENT_CONF="${LAB_DIR}/config/client/strongswan.conf"
SERVER_CONF="${LAB_DIR}/config/server/strongswan.conf"

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root. Use: sudo $0"
    exit 1
fi

# Verify namespaces exist
for ns in ${NS_CLIENT} ${NS_SERVER}; do
    if ! ip netns list | grep -q "^${ns}"; then
        echo "ERROR: Namespace '${ns}' not found. Run sudo scripts/setup.sh first."
        exit 1
    fi
done

# Stop any existing charon instances
echo "=== Stopping any existing charon instances ==="
for pidfile in "${LAB_DIR}/run/client/charon.pid" "${LAB_DIR}/run/server/charon.pid"; do
    if [ -f "${pidfile}" ]; then
        pid=$(cat "${pidfile}")
        if kill -0 "${pid}" 2>/dev/null; then
            kill "${pid}"
            echo "  Stopped charon PID ${pid}"
        fi
        rm -f "${pidfile}"
    fi
done

mkdir -p "${LAB_DIR}/run/client" "${LAB_DIR}/run/server" "${LAB_DIR}/logs"

echo "=== Starting charon-systemd in server namespace ==="
ip netns exec ${NS_SERVER} /usr/sbin/charon-systemd --conf "${SERVER_CONF}" &
SERVER_PID=$!
echo "  Server charon PID: ${SERVER_PID}"

echo "  Waiting for server VICI socket..."
for i in $(seq 1 15); do
    if [ -S "${LAB_DIR}/run/server/charon.vici" ]; then
        echo "  Server VICI socket ready."
        break
    fi
    sleep 1
done

if [ ! -S "${LAB_DIR}/run/server/charon.vici" ]; then
    echo "ERROR: Server VICI socket not created. Check ${LAB_DIR}/logs/server-charon.log"
    exit 1
fi

echo "=== Loading server swanctl configuration ==="
swanctl --socket "${SERVER_VICI}" --load-all --noprompt 2>&1 | tail -3

echo ""
echo "=== Starting charon-systemd in client namespace ==="
ip netns exec ${NS_CLIENT} /usr/sbin/charon-systemd --conf "${CLIENT_CONF}" &
CLIENT_PID=$!
echo "  Client charon PID: ${CLIENT_PID}"

echo "  Waiting for client VICI socket..."
for i in $(seq 1 15); do
    if [ -S "${LAB_DIR}/run/client/charon.vici" ]; then
        echo "  Client VICI socket ready."
        break
    fi
    sleep 1
done

if [ ! -S "${LAB_DIR}/run/client/charon.vici" ]; then
    echo "ERROR: Client VICI socket not created. Check ${LAB_DIR}/logs/client-charon.log"
    exit 1
fi

echo "=== Loading client swanctl configuration ==="
swanctl --socket "${CLIENT_VICI}" --load-all --noprompt 2>&1 | tail -3

echo ""
echo "=== Listing loaded connections ==="
echo "--- Server ---"
swanctl --socket "${SERVER_VICI}" --list-conns 2>&1 | head -20
echo "--- Client ---"
swanctl --socket "${CLIENT_VICI}" --list-conns 2>&1 | head -20

echo ""
echo "=== strongSwan started ==="
echo "Server PID: ${SERVER_PID}  |  Client PID: ${CLIENT_PID}"
echo "Server VICI: ${SERVER_VICI}"
echo "Client VICI: ${CLIENT_VICI}"
echo "Next: sudo scripts/initiate-tunnel.sh"
