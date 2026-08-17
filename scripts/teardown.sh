#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="/home/john/IPsec_Lab"
NS_CLIENT="ipsec-client"
NS_SERVER="ipsec-server"
NS_CAPTURE="ipsec-capture"
BRIDGE="br-ipsec"

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root. Use: sudo $0"
    exit 1
fi

echo "=== Stopping charon daemons ==="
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

# Also kill any charon-systemd processes in namespaces
pids=$(pgrep -f "charon-systemd" 2>/dev/null || true)
if [ -n "${pids}" ]; then
    for pid in ${pids}; do
        kill "${pid}" 2>/dev/null && echo "  Killed orphan charon PID ${pid}" || true
    done
fi

echo "=== Stopping packet capture ==="
if [ -f "${LAB_DIR}/run/capture.pid" ]; then
    pid=$(cat "${LAB_DIR}/run/capture.pid")
    if kill -0 "${pid}" 2>/dev/null; then
        kill "${pid}"
        echo "  Stopped capture PID ${pid}"
    fi
    rm -f "${LAB_DIR}/run/capture.pid"
fi

echo "=== Deleting network namespaces ==="
for ns in ${NS_CLIENT} ${NS_SERVER} ${NS_CAPTURE}; do
    if ip netns list | grep -q "^${ns}"; then
        ip netns delete "${ns}"
        echo "  Deleted: ${ns}"
    else
        echo "  Not found: ${ns}"
    fi
done

echo "=== Deleting bridge ==="
if ip link show "${BRIDGE}" &>/dev/null; then
    ip link delete "${BRIDGE}"
    echo "  Deleted: ${BRIDGE}"
fi

echo "=== Cleaning up runtime files ==="
rm -f "${LAB_DIR}/run/client/charon.vici"
rm -f "${LAB_DIR}/run/server/charon.vici"
rm -f "${LAB_DIR}/run/client/charon.pid"
rm -f "${LAB_DIR}/run/server/charon.pid"
rm -f "${LAB_DIR}/run/capture.pid"

echo ""
echo "=== Teardown complete ==="
echo "Captures preserved in: ${LAB_DIR}/captures/"
echo "Logs preserved in: ${LAB_DIR}/logs/"
