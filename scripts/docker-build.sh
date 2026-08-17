#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="/home/john/IPsec_Lab"
PKI_CMD="/usr/bin/pki"
PKI_DIR="${LAB_DIR}/pki"

# Use docker compose or docker-compose depending on what's available
if docker compose version &>/dev/null 2>&1; then
    DOCKER_COMPOSE="docker compose"
elif docker-compose version &>/dev/null 2>&1; then
    DOCKER_COMPOSE="docker-compose"
else
    echo "ERROR: Neither 'docker compose' nor 'docker-compose' found."
    echo "Install with: sudo apt install docker-compose"
    echo ""
    echo "Alternatively, use the namespace-based lab (no Docker needed):"
    echo "  sudo scripts/run-full-lab.sh"
    exit 1
fi

echo "============================================"
echo "  IPsec Lab - Docker Build & Full Run"
echo "============================================"
echo ""

# ============================================================
# STEP 1: Generate PKI
# ============================================================
echo "=== STEP 1: Generating PKI ==="

mkdir -p "${PKI_DIR}"/{ca,client,server}

${PKI_CMD} --gen --type ecdsa --size 256 --outform pem \
    > "${PKI_DIR}/ca/ca.key" 2>/dev/null
${PKI_CMD} --self --in "${PKI_DIR}/ca/ca.key" --type ecdsa \
    --dn "C=US, O=IPsec Lab, CN=IPsec Lab Root CA" \
    --ca --lifetime 3650 --outform pem > "${PKI_DIR}/ca/ca.pem"
echo "  CA key + cert"

${PKI_CMD} --gen --type ecdsa --size 256 --outform pem \
    > "${PKI_DIR}/server/server.key" 2>/dev/null
${PKI_CMD} --req --in "${PKI_DIR}/server/server.key" --type ecdsa \
    --dn "C=US, O=IPsec Lab, CN=ipsec-server.lab.local" \
    --san "ip:10.10.0.20" --outform pem > "${PKI_DIR}/server/server.csr" 2>/dev/null
${PKI_CMD} --issue --in "${PKI_DIR}/server/server.csr" --type pkcs10 \
    --cacert "${PKI_DIR}/ca/ca.pem" --cakey "${PKI_DIR}/ca/ca.key" \
    --flag serverAuth --san "ip:10.10.0.20" --lifetime 730 \
    --outform pem > "${PKI_DIR}/server/server.pem"
echo "  Server key + cert"

${PKI_CMD} --gen --type ecdsa --size 256 --outform pem \
    > "${PKI_DIR}/client/client.key" 2>/dev/null
${PKI_CMD} --req --in "${PKI_DIR}/client/client.key" --type ecdsa \
    --dn "C=US, O=IPsec Lab, CN=ipsec-client.lab.local" \
    --san "ip:10.10.0.10" --outform pem > "${PKI_DIR}/client/client.csr" 2>/dev/null
${PKI_CMD} --issue --in "${PKI_DIR}/client/client.csr" --type pkcs10 \
    --cacert "${PKI_DIR}/ca/ca.pem" --cakey "${PKI_DIR}/ca/ca.key" \
    --flag clientAuth --san "ip:10.10.0.10" --lifetime 730 \
    --outform pem > "${PKI_DIR}/client/client.pem"
echo "  Client key + cert"

# Install certs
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
# STEP 2: Build Docker image
# ============================================================
echo "=== STEP 2: Building Docker image ==="
${DOCKER_COMPOSE} build 2>&1
echo ""

# ============================================================
# STEP 3: Start containers
# ============================================================
echo "=== STEP 3: Starting containers ==="
${DOCKER_COMPOSE} up -d 2>&1
echo ""

echo "Waiting for containers to initialize..."
sleep 8

# ============================================================
# STEP 4: Check containers
# ============================================================
echo "=== STEP 4: Container status ==="
${DOCKER_COMPOSE} ps 2>&1
echo ""

# Check that charon is running in both containers
echo "Checking charon processes..."
docker exec ipsec-server pgrep -a charon 2>/dev/null || echo "  WARNING: No charon in server"
docker exec ipsec-client pgrep -a charon 2>/dev/null || echo "  WARNING: No charon in client"
echo ""

# Check charon logs if charon isn't running
if ! docker exec ipsec-server pgrep charon &>/dev/null; then
    echo "=== Server charon log ==="
    docker exec ipsec-server cat /ipsec-lab/logs/server-charon.log 2>/dev/null | tail -30
    echo ""
fi

# ============================================================
# STEP 5: Find Docker bridge interface and start capture
# ============================================================
echo "=== STEP 5: Starting packet capture on Docker bridge ==="

# Find the bridge interface for our network
BRIDGE_IF=$(docker network inspect ipsec-lab_ipsec-net 2>/dev/null | python3 -c "
import sys, json
data = json.load(sys.stdin)
print(data[0]['Options']['com.docker.network.bridge.name'] if 'Options' in data[0] and 'com.docker.network.bridge.name' in data[0]['Options'] else '')
" 2>/dev/null || true)

if [ -z "${BRIDGE_IF}" ]; then
    # Try to find it by looking at docker network interfaces
    NET_ID=$(docker network ls --filter name=ipsec-lab_ipsec-net -q 2>/dev/null | head -1)
    if [ -n "${NET_ID}" ]; then
        BRIDGE_IF="br-${NET_ID:0:12}"
    fi
fi

TIMESTAMP=$(date +%Y%m%d-%H%M%S)
PCAP_FILE="${LAB_DIR}/captures/full-session-${TIMESTAMP}.pcap"

if [ -n "${BRIDGE_IF}" ] && ip link show "${BRIDGE_IF}" &>/dev/null; then
    echo "  Bridge interface: ${BRIDGE_IF}"
    tcpdump -i "${BRIDGE_IF}" -w "${PCAP_FILE}" \
        "udp port 500 or udp port 4500 or proto 50" \
        -U 2>/dev/null &
    CAPTURE_PID=$!
    echo "  Capture PID: ${CAPTURE_PID}"
else
    echo "  WARNING: Could not find Docker bridge interface."
    echo "  Trying capture on any interface with IPsec filter..."
    tcpdump -i any -w "${PCAP_FILE}" \
        "udp port 500 or udp port 4500 or proto 50" \
        -U 2>/dev/null &
    CAPTURE_PID=$!
    echo "  Capture PID: ${CAPTURE_PID} (any interface)"
fi
sleep 2
echo ""

# ============================================================
# STEP 6: Initiate IPsec tunnels
# ============================================================
echo "=== STEP 6: Initiating IPsec tunnels ==="

echo "--- Transport mode ---"
docker exec ipsec-client swanctl --socket unix:///ipsec-lab/run/client/charon.vici \
    --initiate --child esp-transport 2>&1
sleep 2

echo "--- Tunnel mode ---"
docker exec ipsec-client swanctl --socket unix:///ipsec-lab/run/client/charon.vici \
    --initiate --child esp-tunnel 2>&1
sleep 2
echo ""

# ============================================================
# STEP 7: Test connectivity
# ============================================================
echo "=== STEP 7: Testing connectivity ==="
docker exec ipsec-client ping -c 5 10.10.0.20 2>&1
echo ""

# ============================================================
# STEP 8: Show SA status
# ============================================================
echo "=== STEP 8: SA status ==="
echo "--- Client ---"
docker exec ipsec-client swanctl --socket unix:///ipsec-lab/run/client/charon.vici --list-sas 2>&1 || true
echo ""
echo "--- Server ---"
docker exec ipsec-server swanctl --socket unix:///ipsec-lab/run/server/charon.vici --list-sas 2>&1 || true
echo ""

# ============================================================
# STEP 9: XFRM state
# ============================================================
echo "=== STEP 9: XFRM state ==="
echo "--- Client ---"
docker exec ipsec-client ip xfrm state 2>&1 | head -40
echo ""
echo "--- Client policies ---"
docker exec ipsec-client ip xfrm policy 2>&1 | head -20
echo ""

# ============================================================
# STEP 10: Stop capture and analyze
# ============================================================
echo "=== STEP 10: Stopping capture and analyzing ==="

kill ${CAPTURE_PID} 2>/dev/null || true
sleep 2

if [ -f "${PCAP_FILE}" ]; then
    echo "  Capture file: ${PCAP_FILE}"
    echo "  Capture size: $(du -h ${PCAP_FILE} | cut -f1)"
    echo ""

    ANALYSIS_FILE="${LAB_DIR}/captures/analysis-${TIMESTAMP}.txt"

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
        echo "tshark not available. Raw tcpdump output:"
        tcpdump -r "${PCAP_FILE}" -nn 2>&1 | head -50
    fi
else
    echo "ERROR: No capture file found at ${PCAP_FILE}"
fi

echo ""
echo "=== LAB RUN COMPLETE ==="
echo ""
echo "Containers are still running. Useful commands:"
echo "  ${DOCKER_COMPOSE} ps                    - Check container status"
echo "  ${DOCKER_COMPOSE} logs ipsec-client     - View client logs"
echo "  ${DOCKER_COMPOSE} logs ipsec-server     - View server logs"
echo "  docker exec -it ipsec-client bash    - Shell into client"
echo "  docker exec -it ipsec-server bash    - Shell into server"
echo "  ${DOCKER_COMPOSE} down                  - Stop and remove containers"
