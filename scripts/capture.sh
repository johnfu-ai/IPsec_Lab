#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="/home/john/IPsec_Lab"
CAPTURE_DIR="${LAB_DIR}/captures"
NS_CAPTURE="ipsec-capture"
IFACE="veth-m1"

# Capture type: ike, esp, full (default)
CAPTURE_TYPE="${1:-full}"

mkdir -p "${CAPTURE_DIR}"

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root. Use: sudo $0"
    exit 1
fi

if ! ip netns list | grep -q "^${NS_CAPTURE}"; then
    echo "ERROR: Namespace '${NS_CAPTURE}' not found. Run sudo scripts/setup.sh first."
    exit 1
fi

TIMESTAMP=$(date +%Y%m%d-%H%M%S)

case "${CAPTURE_TYPE}" in
    ike)
        FILTER="udp port 500 or udp port 4500"
        OUTFILE="${CAPTURE_DIR}/ike-${TIMESTAMP}.pcap"
        ;;
    esp)
        FILTER="proto 50"
        OUTFILE="${CAPTURE_DIR}/esp-${TIMESTAMP}.pcap"
        ;;
    full)
        FILTER="udp port 500 or udp port 4500 or proto 50"
        OUTFILE="${CAPTURE_DIR}/full-session-${TIMESTAMP}.pcap"
        ;;
    *)
        echo "Usage: $0 [ike|esp|full]"
        exit 1
        ;;
esac

# Stop any existing capture
if [ -f "${LAB_DIR}/run/capture.pid" ]; then
    OLD_PID=$(cat "${LAB_DIR}/run/capture.pid")
    if kill -0 "${OLD_PID}" 2>/dev/null; then
        kill "${OLD_PID}" 2>/dev/null || true
        echo "Stopped previous capture (PID ${OLD_PID})"
    fi
    rm -f "${LAB_DIR}/run/capture.pid"
fi

echo "=== Starting packet capture ==="
echo "  Type: ${CAPTURE_TYPE}"
echo "  Filter: ${FILTER}"
echo "  Interface: ${IFACE} (in ${NS_CAPTURE} namespace)"
echo "  Output: ${OUTFILE}"
echo ""

ip netns exec ${NS_CAPTURE} tcpdump -i ${IFACE} -w "${OUTFILE}" "${FILTER}" &
TCPDUMP_PID=$!

echo "${TCPDUMP_PID}" > "${LAB_DIR}/run/capture.pid"
echo "Capture running with PID: ${TCPDUMP_PID}"
echo ""
echo "To stop: sudo kill ${TCPDUMP_PID}"
echo "To analyze: tshark -r ${OUTFILE}"
