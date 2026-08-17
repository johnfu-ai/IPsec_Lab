#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="/home/john/IPsec_Lab"
CAPTURE_DIR="${LAB_DIR}/captures"
LOG_DIR="${LAB_DIR}/logs"
RUN_DIR="${LAB_DIR}/run"
PKI_CMD="/usr/bin/pki"
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
PCAP_FILE="${CAPTURE_DIR}/full-session-${TIMESTAMP}.pcap"
ANALYSIS_FILE="${CAPTURE_DIR}/analysis-${TIMESTAMP}.txt"

BRIDGE="br-ipsec"
SUBNET="10.10.0"
NS_CLIENT="ipsec-client"
NS_SERVER="ipsec-server"
NS_CAPTURE="ipsec-capture"

CLIENT_VICI="unix://${RUN_DIR}/client/charon.vici"
SERVER_VICI="unix://${RUN_DIR}/server/charon.vici"

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root. Use: sudo $0"
    exit 1
fi

echo "============================================"
echo "  IPsec Lab - Automated Full Run"
echo "============================================"
echo ""

# ============================================================
# PHASE 1: Cleanup
# ============================================================
echo "=== PHASE 1: Cleanup ==="

pids=$(pgrep -f "charon-systemd" 2>/dev/null || true)
if [ -n "${pids}" ]; then
    for pid in ${pids}; do kill "${pid}" 2>/dev/null || true; done
    echo "  Killed existing charon processes"
fi
sleep 1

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

rm -f "${RUN_DIR}"/*/charon.vici "${RUN_DIR}"/*/charon.pid "${RUN_DIR}"/capture.pid
mkdir -p "${RUN_DIR}/client" "${RUN_DIR}/server" "${LOG_DIR}" "${CAPTURE_DIR}"

echo "  Cleanup complete"
echo ""

# ============================================================
# PHASE 2: Create network topology
# ============================================================
echo "=== PHASE 2: Network Setup ==="

for ns in ${NS_CLIENT} ${NS_SERVER} ${NS_CAPTURE}; do
    ip netns add "${ns}"
    ip netns exec "${ns}" ip link set lo up
done

ip link add name "${BRIDGE}" type bridge
ip link set "${BRIDGE}" up
ip addr add "${SUBNET}.1/24" dev "${BRIDGE}"
echo "  Bridge ${BRIDGE} created"

for entry in "veth-c0:veth-c1:${NS_CLIENT}:${SUBNET}.10" \
             "veth-s0:veth-s1:${NS_SERVER}:${SUBNET}.20" \
             "veth-m0:veth-m1:${NS_CAPTURE}:${SUBNET}.30"; do
    IFS=':' read -r host_veth ns_veth ns ip_addr <<< "${entry}"

    ip link add "${host_veth}" type veth peer name "${ns_veth}"
    ip link set "${host_veth}" master "${BRIDGE}"
    ip link set "${host_veth}" up

    ip link set "${ns_veth}" netns "${ns}"
    ip netns exec "${ns}" ip addr add "${ip_addr}/24" dev "${ns_veth}"
    ip netns exec "${ns}" ip link set "${ns_veth}" up
    ip netns exec "${ns}" ip link set lo up
    ip netns exec "${ns}" ip route add default via "${SUBNET}.1"

    echo "  ${ns}: ${ns_veth} ${ip_addr}/24"
done

ip netns exec ${NS_CAPTURE} ip link set veth-m1 promisc on

for ns in ${NS_CLIENT} ${NS_SERVER} ${NS_CAPTURE}; do
    ip netns exec "${ns}" sysctl -w net.ipv4.conf.all.rp_filter=0 >/dev/null 2>&1
    ip netns exec "${ns}" sysctl -w net.ipv4.conf.default.rp_filter=0 >/dev/null 2>&1
done
iptables -F FORWARD 2>/dev/null || true
iptables -P FORWARD ACCEPT 2>/dev/null || true

echo "  Verifying connectivity..."
ip netns exec ${NS_CLIENT} ping -c 2 -W 2 ${SUBNET}.20 2>&1 | tail -2
echo ""

# ============================================================
# PHASE 3: PKI Setup
# ============================================================
echo "=== PHASE 3: PKI Setup ==="

PKI_DIR="${LAB_DIR}/pki"
mkdir -p "${PKI_DIR}"/{ca,client,server}

CA_DN="C=US, O=IPsec Lab, CN=IPsec Lab Root CA"
SERVER_DN="C=US, O=IPsec Lab, CN=ipsec-server.lab.local"
CLIENT_DN="C=US, O=IPsec Lab, CN=ipsec-client.lab.local"

${PKI_CMD} --gen --type ecdsa --size 256 --outform pem > "${PKI_DIR}/ca/ca.key" 2>/dev/null
${PKI_CMD} --self --in "${PKI_DIR}/ca/ca.key" --type ecdsa \
    --dn "${CA_DN}" --ca --lifetime 3650 --outform pem > "${PKI_DIR}/ca/ca.pem"
echo "  CA key + cert"

${PKI_CMD} --gen --type ecdsa --size 256 --outform pem > "${PKI_DIR}/server/server.key" 2>/dev/null
${PKI_CMD} --req --in "${PKI_DIR}/server/server.key" --type ecdsa \
    --dn "${SERVER_DN}" --san "ip:10.10.0.20" --outform pem > "${PKI_DIR}/server/server.csr" 2>/dev/null
${PKI_CMD} --issue --in "${PKI_DIR}/server/server.csr" --type pkcs10 \
    --cacert "${PKI_DIR}/ca/ca.pem" --cakey "${PKI_DIR}/ca/ca.key" \
    --flag serverAuth --san "ip:10.10.0.20" --lifetime 730 \
    --outform pem > "${PKI_DIR}/server/server.pem"
echo "  Server key + cert"

${PKI_CMD} --gen --type ecdsa --size 256 --outform pem > "${PKI_DIR}/client/client.key" 2>/dev/null
${PKI_CMD} --req --in "${PKI_DIR}/client/client.key" --type ecdsa \
    --dn "${CLIENT_DN}" --san "ip:10.10.0.10" --outform pem > "${PKI_DIR}/client/client.csr" 2>/dev/null
${PKI_CMD} --issue --in "${PKI_DIR}/client/client.csr" --type pkcs10 \
    --cacert "${PKI_DIR}/ca/ca.pem" --cakey "${PKI_DIR}/ca/ca.key" \
    --flag clientAuth --san "ip:10.10.0.10" --lifetime 730 \
    --outform pem > "${PKI_DIR}/client/client.pem"
echo "  Client key + cert"

cp "${PKI_DIR}/ca/ca.pem" "${LAB_DIR}/config/server/swanctl/x509ca/ca.pem"
cp "${PKI_DIR}/server/server.pem" "${LAB_DIR}/config/server/swanctl/x509/server.pem"
cp "${PKI_DIR}/server/server.key" "${LAB_DIR}/config/server/swanctl/private/server.key"
chmod 600 "${LAB_DIR}/config/server/swanctl/private/server.key"

cp "${PKI_DIR}/ca/ca.pem" "${LAB_DIR}/config/client/swanctl/x509ca/ca.pem"
cp "${PKI_DIR}/client/client.pem" "${LAB_DIR}/config/client/swanctl/x509/client.pem"
cp "${PKI_DIR}/client/client.key" "${LAB_DIR}/config/client/swanctl/private/client.key"
chmod 600 "${LAB_DIR}/config/client/swanctl/private/client.key"

echo "  Certificates installed"
echo ""

# ============================================================
# PHASE 4: Generate strongSwan configs for namespace mode
# ============================================================
echo "=== PHASE 4: Writing strongSwan configs ==="

# Server config
cat > "${RUN_DIR}/server-strongswan.conf" << 'SWANCONf'
charon-systemd {
    journal {
        default = 0
    }
}

charon {
    load_modular = yes
    threads = 2

    syslog {
        daemon {
            default = 0
        }
    }

    filelog {
SWANCONf
echo "        ${LOG_DIR}/server-charon.log {" >> "${RUN_DIR}/server-strongswan.conf"
cat >> "${RUN_DIR}/server-strongswan.conf" << 'SWANCONf'
            time_format = %b %e %T
            default = 2
            ike = 3
            cfg = 2
            net = 2
            esp = 2
        }
    }

    plugins {
        include /etc/strongswan.d/charon/*.conf

        vici {
            load = yes
SWANCONf
echo "            socket = unix://${RUN_DIR}/server/charon.vici" >> "${RUN_DIR}/server-strongswan.conf"
cat >> "${RUN_DIR}/server-strongswan.conf" << 'SWANCONf'
        }
    }
}

SWANCONf
echo "piddir = ${RUN_DIR}/server" >> "${RUN_DIR}/server-strongswan.conf"
echo "" >> "${RUN_DIR}/server-strongswan.conf"
echo "include /etc/strongswan.d/*.conf" >> "${RUN_DIR}/server-strongswan.conf"

# Client config
cat > "${RUN_DIR}/client-strongswan.conf" << 'SWANCONf'
charon-systemd {
    journal {
        default = 0
    }
}

charon {
    load_modular = yes
    threads = 2

    syslog {
        daemon {
            default = 0
        }
    }

    filelog {
SWANCONf
echo "        ${LOG_DIR}/client-charon.log {" >> "${RUN_DIR}/client-strongswan.conf"
cat >> "${RUN_DIR}/client-strongswan.conf" << 'SWANCONf'
            time_format = %b %e %T
            default = 2
            ike = 3
            cfg = 2
            net = 2
            esp = 2
        }
    }

    plugins {
        include /etc/strongswan.d/charon/*.conf

        vici {
            load = yes
SWANCONf
echo "            socket = unix://${RUN_DIR}/client/charon.vici" >> "${RUN_DIR}/client-strongswan.conf"
cat >> "${RUN_DIR}/client-strongswan.conf" << 'SWANCONf'
        }
    }
}

SWANCONf
echo "piddir = ${RUN_DIR}/client" >> "${RUN_DIR}/client-strongswan.conf"
echo "" >> "${RUN_DIR}/client-strongswan.conf"
echo "include /etc/strongswan.d/*.conf" >> "${RUN_DIR}/client-strongswan.conf"

# Create swanctl symlinks under piddir (strongSwan looks for ${piddir}/swanctl/)
rm -rf "${RUN_DIR}/server/swanctl"
ln -s "${LAB_DIR}/config/server/swanctl" "${RUN_DIR}/server/swanctl"

rm -rf "${RUN_DIR}/client/swanctl"
ln -s "${LAB_DIR}/config/client/swanctl" "${RUN_DIR}/client/swanctl"

echo "  Server config: ${RUN_DIR}/server-strongswan.conf"
echo "  Client config: ${RUN_DIR}/client-strongswan.conf"
echo ""

# Disable AppArmor for charon
if [ -f /etc/apparmor.d/usr.sbin.charon-systemd ]; then
    if command -v aa-disable &>/dev/null; then
        aa-disable /etc/apparmor.d/usr.sbin.charon-systemd 2>/dev/null || true
    fi
fi

# Stop system strongswan
systemctl stop strongswan 2>/dev/null || true
systemctl stop strongswan-swanctl 2>/dev/null || true
systemctl stop charon-systemd 2>/dev/null || true

# ============================================================
# PHASE 5: Start strongSwan
# ============================================================
echo "=== PHASE 5: Starting strongSwan ==="

ip netns exec ${NS_SERVER} /usr/sbin/charon-systemd \
    --conf "${RUN_DIR}/server-strongswan.conf" &
SERVER_PID=$!
echo "  Server charon PID: ${SERVER_PID}"

for i in $(seq 1 30); do
    if [ -S "${RUN_DIR}/server/charon.vici" ]; then break; fi
    if ! kill -0 ${SERVER_PID} 2>/dev/null; then
        echo "ERROR: Server charon crashed"
        cat "${LOG_DIR}/server-charon.log" 2>/dev/null | tail -30
        exit 1
    fi
    sleep 0.5
done

if [ ! -S "${RUN_DIR}/server/charon.vici" ]; then
    echo "ERROR: Server VICI socket not created"
    cat "${LOG_DIR}/server-charon.log" 2>/dev/null | tail -30
    exit 1
fi
echo "  Server VICI socket ready"

swanctl --socket "${SERVER_VICI}" --load-all --noprompt 2>&1 | tail -5

ip netns exec ${NS_CLIENT} /usr/sbin/charon-systemd \
    --conf "${RUN_DIR}/client-strongswan.conf" &
CLIENT_PID=$!
echo "  Client charon PID: ${CLIENT_PID}"

for i in $(seq 1 30); do
    if [ -S "${RUN_DIR}/client/charon.vici" ]; then break; fi
    if ! kill -0 ${CLIENT_PID} 2>/dev/null; then
        echo "ERROR: Client charon crashed"
        cat "${LOG_DIR}/client-charon.log" 2>/dev/null | tail -30
        exit 1
    fi
    sleep 0.5
done

if [ ! -S "${RUN_DIR}/client/charon.vici" ]; then
    echo "ERROR: Client VICI socket not created"
    cat "${LOG_DIR}/client-charon.log" 2>/dev/null | tail -30
    exit 1
fi
echo "  Client VICI socket ready"

swanctl --socket "${CLIENT_VICI}" --load-all --noprompt 2>&1 | tail -5
sleep 1
echo ""

# ============================================================
# PHASE 6: Start capture
# ============================================================
echo "=== PHASE 6: Starting packet capture ==="

ip netns exec ${NS_CAPTURE} tcpdump -i veth-m1 \
    -w "${PCAP_FILE}" \
    "udp port 500 or udp port 4500 or proto 50" \
    -U 2>/dev/null &
CAPTURE_PID=$!
echo "  Capture PID: ${CAPTURE_PID}"
echo "  Output: ${PCAP_FILE}"
sleep 2
echo ""

# ============================================================
# PHASE 7: Initiate IPsec tunnels
# ============================================================
echo "=== PHASE 7: Initiating IPsec tunnels ==="

echo "--- Transport mode ---"
swanctl --socket "${CLIENT_VICI}" --initiate --child esp-transport 2>&1
sleep 2

echo "--- Tunnel mode ---"
swanctl --socket "${CLIENT_VICI}" --initiate --child esp-tunnel 2>&1
sleep 2
echo ""

# ============================================================
# PHASE 8: Generate traffic
# ============================================================
echo "=== PHASE 8: Generating traffic ==="

echo "  Ping client -> server:"
ip netns exec ${NS_CLIENT} ping -c 5 -W 2 10.10.0.20 2>&1

sleep 1
echo ""

# ============================================================
# PHASE 9: Show SA status
# ============================================================
echo "=== PHASE 9: SA Status ==="

echo "--- Client SAs ---"
swanctl --socket "${CLIENT_VICI}" --list-sas 2>&1 || echo "  No SAs found"

echo ""
echo "--- Server SAs ---"
swanctl --socket "${SERVER_VICI}" --list-sas 2>&1 || echo "  No SAs found"

echo ""
echo "--- XFRM state (client) ---"
ip netns exec ${NS_CLIENT} ip xfrm state 2>&1 | head -40

echo ""
echo "--- XFRM policies (client) ---"
ip netns exec ${NS_CLIENT} ip xfrm policy 2>&1 | head -20

# ============================================================
# PHASE 10: Stop capture and analyze
# ============================================================
echo ""
echo "=== PHASE 10: Stopping capture and analyzing ==="

kill ${CAPTURE_PID} 2>/dev/null || true
sleep 2

if [ -f "${PCAP_FILE}" ]; then
    echo "  Capture file: ${PCAP_FILE}"
    echo "  Capture size: $(du -h ${PCAP_FILE} | cut -f1)"
    echo ""

    if command -v tshark &>/dev/null; then
        echo "============================================" | tee "${ANALYSIS_FILE}"
        echo "  PROTOCOL ANALYSIS REPORT" | tee -a "${ANALYSIS_FILE}"
        echo "  Generated: $(date)" | tee -a "${ANALYSIS_FILE}"
        echo "  Capture: ${PCAP_FILE}" | tee -a "${ANALYSIS_FILE}"
        echo "============================================" | tee -a "${ANALYSIS_FILE}"
        echo "" | tee -a "${ANALYSIS_FILE}"

        echo "=== PACKET SUMMARY ===" | tee -a "${ANALYSIS_FILE}"
        tshark -r "${PCAP_FILE}" -q -z io,phs 2>&1 | tee -a "${ANALYSIS_FILE}"
        echo "" | tee -a "${ANALYSIS_FILE}"

        echo "=== ALL PACKETS ===" | tee -a "${ANALYSIS_FILE}"
        tshark -r "${PCAP_FILE}" -nn 2>/dev/null | tee -a "${ANALYSIS_FILE}"
        echo "" | tee -a "${ANALYSIS_FILE}"

        echo "=== IKEv2 EXCHANGE ANALYSIS ===" | tee -a "${ANALYSIS_FILE}"
        echo "" | tee -a "${ANALYSIS_FILE}"

        echo "--- IKE_SA_INIT (exchange type 34) ---" | tee -a "${ANALYSIS_FILE}"
        tshark -r "${PCAP_FILE}" -Y "ikev2.exch_type == 34" -V 2>/dev/null | head -120 | tee -a "${ANALYSIS_FILE}"
        echo "" | tee -a "${ANALYSIS_FILE}"

        echo "--- IKE_AUTH (exchange type 35) ---" | tee -a "${ANALYSIS_FILE}"
        tshark -r "${PCAP_FILE}" -Y "ikev2.exch_type == 35" -V 2>/dev/null | head -120 | tee -a "${ANALYSIS_FILE}"
        echo "" | tee -a "${ANALYSIS_FILE}"

        echo "=== ESP PACKET ANALYSIS ===" | tee -a "${ANALYSIS_FILE}"
        echo "" | tee -a "${ANALYSIS_FILE}"

        echo "--- ESP SPI + Sequence Numbers ---" | tee -a "${ANALYSIS_FILE}"
        tshark -r "${PCAP_FILE}" -Y "esp" -T fields \
            -e frame.number -e ip.src -e ip.dst -e esp.spi -e esp.sequence -e frame.len \
            2>/dev/null | tee -a "${ANALYSIS_FILE}"
        echo "" | tee -a "${ANALYSIS_FILE}"

        echo "=== STATISTICS ===" | tee -a "${ANALYSIS_FILE}"
        total=$(tshark -r "${PCAP_FILE}" -T fields -e frame.number 2>/dev/null | wc -l)
        ike_count=$(tshark -r "${PCAP_FILE}" -Y "udp.port == 500 or udp.port == 4500" -T fields -e frame.number 2>/dev/null | wc -l)
        esp_count=$(tshark -r "${PCAP_FILE}" -Y "esp" -T fields -e frame.number 2>/dev/null | wc -l)
        echo "Total packets: ${total}" | tee -a "${ANALYSIS_FILE}"
        echo "IKE packets:   ${ike_count}" | tee -a "${ANALYSIS_FILE}"
        echo "ESP packets:   ${esp_count}" | tee -a "${ANALYSIS_FILE}"
        echo "" | tee -a "${ANALYSIS_FILE}"

        echo "Unique ESP SPIs:" | tee -a "${ANALYSIS_FILE}"
        tshark -r "${PCAP_FILE}" -Y "esp" -T fields -e esp.spi 2>/dev/null | sort -u | tee -a "${ANALYSIS_FILE}"
        echo "" | tee -a "${ANALYSIS_FILE}"

        echo "=== IKE PROPOSAL DETAILS ===" | tee -a "${ANALYSIS_FILE}"
        tshark -r "${PCAP_FILE}" -Y "ikev2.sa" -T fields \
            -e frame.number -e ikev2.proposal.encr -e ikev2.proposal.integ -e ikev2.proposal.dh \
            2>/dev/null | tee -a "${ANALYSIS_FILE}"
        echo "" | tee -a "${ANALYSIS_FILE}"

        echo "============================================" | tee -a "${ANALYSIS_FILE}"
        echo "  ANALYSIS COMPLETE" | tee -a "${ANALYSIS_FILE}"
        echo "  Report: ${ANALYSIS_FILE}" | tee -a "${ANALYSIS_FILE}"
        echo "============================================" | tee -a "${ANALYSIS_FILE}"
    else
        echo "tshark not available. Using tcpdump for basic output..."
        tcpdump -r "${PCAP_FILE}" -nn 2>&1 | head -50
    fi
else
    echo "ERROR: No capture file found"
fi

echo ""
echo "=== LAB RUN COMPLETE ==="
echo "Capture: ${PCAP_FILE}"
echo "Analysis: ${ANALYSIS_FILE}"
echo "Client log: ${LOG_DIR}/client-charon.log"
echo "Server log: ${LOG_DIR}/server-charon.log"
echo ""
echo "To teardown: sudo scripts/teardown.sh"
