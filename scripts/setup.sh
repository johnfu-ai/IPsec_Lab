#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="/home/john/IPsec_Lab"
BRIDGE="br-ipsec"
SUBNET="10.10.0"

NS_CLIENT="ipsec-client"
NS_SERVER="ipsec-server"
NS_CAPTURE="ipsec-capture"

# veth definitions: host-side:ns-side:namespace:ip
VETHS=(
    "veth-c0:veth-c1:${NS_CLIENT}:${SUBNET}.10"
    "veth-s0:veth-s1:${NS_SERVER}:${SUBNET}.20"
    "veth-m0:veth-m1:${NS_CAPTURE}:${SUBNET}.30"
)

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root. Use: sudo $0"
    exit 1
fi

echo "=== Cleaning up any existing lab namespaces ==="
for ns in ${NS_CLIENT} ${NS_SERVER} ${NS_CAPTURE}; do
    if ip netns list | grep -q "^${ns}"; then
        ip netns delete "${ns}"
        echo "  Deleted namespace: ${ns}"
    fi
done

if ip link show "${BRIDGE}" &>/dev/null; then
    ip link delete "${BRIDGE}"
    echo "  Deleted bridge: ${BRIDGE}"
fi

echo "=== Creating network namespaces ==="
for ns in ${NS_CLIENT} ${NS_SERVER} ${NS_CAPTURE}; do
    ip netns add "${ns}"
    ip netns exec "${ns}" ip link set lo up
    echo "  Created: ${ns}"
done

echo "=== Creating bridge ==="
ip link add name "${BRIDGE}" type bridge
ip link set "${BRIDGE}" up
ip addr add "${SUBNET}.1/24" dev "${BRIDGE}"
echo "  Bridge ${BRIDGE} created with IP ${SUBNET}.1/24"

echo "=== Creating veth pairs and connecting to namespaces ==="
for entry in "${VETHS[@]}"; do
    IFS=':' read -r host_veth ns_veth ns ip_addr <<< "${entry}"

    ip link add "${host_veth}" type veth peer name "${ns_veth}"
    ip link set "${host_veth}" master "${BRIDGE}"
    ip link set "${host_veth}" up

    ip link set "${ns_veth}" netns "${ns}"
    ip netns exec "${ns}" ip addr add "${ip_addr}/24" dev "${ns_veth}"
    ip netns exec "${ns}" ip link set "${ns_veth}" up
    ip netns exec "${ns}" ip link set lo up

    ip netns exec "${ns}" ip route add default via "${SUBNET}.1"

    echo "  ${ns}: ${ns_veth} ${ip_addr}/24 -> ${host_veth} -> ${BRIDGE}"
done

echo "=== Setting capture interface to promiscuous mode ==="
ip netns exec "${NS_CAPTURE}" ip link set veth-m1 promisc on

echo "=== Creating runtime directories ==="
mkdir -p "${LAB_DIR}/run/client" "${LAB_DIR}/run/server"
mkdir -p "${LAB_DIR}/logs" "${LAB_DIR}/captures"

echo "=== Verifying connectivity ==="
echo "  Client -> Server:"
ip netns exec "${NS_CLIENT}" ping -c 2 "${SUBNET}.20"
echo "  Client -> Capture:"
ip netns exec "${NS_CLIENT}" ping -c 2 "${SUBNET}.30"
echo "  Server -> Client:"
ip netns exec "${NS_SERVER}" ping -c 2 "${SUBNET}.10"

echo ""
echo "=== Setup complete ==="
echo "Namespaces: ${NS_CLIENT}, ${NS_SERVER}, ${NS_CAPTURE}"
echo "Bridge: ${BRIDGE} (${SUBNET}.1/24)"
echo "Next: sudo scripts/pki-setup.sh"
