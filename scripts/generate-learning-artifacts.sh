#!/usr/bin/env bash
# Generate IPsec pcap + decoded dumps for study (no host sudo required).
# Captures on the client container's eth0, then decodes with tshark.
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${LAB_DIR}/captures/learning"
PCAP_FILE="${OUT_DIR}/full-session.pcap"
# swanctl 6 dropped --socket; it talks to unix:///var/run/charon.vici inside each container
SWANCTL_URI="unix:///run/charon.vici"

cd "${LAB_DIR}"

if docker compose version &>/dev/null; then
    DC="docker compose"
elif docker-compose version &>/dev/null; then
    DC="docker-compose"
else
    echo "ERROR: docker compose not found"
    exit 1
fi

if ! command -v tshark &>/dev/null; then
    echo "ERROR: tshark not found on host. Install with: sudo apt install tshark"
    exit 1
fi

mkdir -p "${OUT_DIR}"
rm -f "${OUT_DIR}"/*.txt "${OUT_DIR}"/*.pcap "${OUT_DIR}"/*.json

echo "=== Starting IPsec lab containers ==="
${DC} up -d --force-recreate

echo "Waiting for charon and swanctl configs..."
for i in $(seq 1 60); do
    if docker exec ipsec-client test -S /run/charon.vici \
        && docker exec ipsec-server test -S /run/charon.vici \
        && docker exec ipsec-client swanctl --list-conns 2>/dev/null | grep -q "ipsec-transport"; then
        echo "  charon + connections ready."
        break
    fi
    if [ "${i}" -eq 60 ]; then
        echo "ERROR: charon did not become ready"
        ${DC} logs --tail 80 || true
        exit 1
    fi
    sleep 0.5
done
sleep 1

echo "=== Starting tcpdump inside ipsec-client ==="
docker exec ipsec-client pkill tcpdump >/dev/null 2>&1 || true
docker exec -d ipsec-client tcpdump -i eth0 -U -w /ipsec-lab/captures/learning/full-session.pcap \
    "udp port 500 or udp port 4500 or proto 50"
sleep 2

echo "=== Initiating CHILD_SAs ==="
docker exec ipsec-client swanctl --initiate --child esp-transport --uri "${SWANCTL_URI}"
sleep 2
docker exec ipsec-client swanctl --initiate --child esp-tunnel --uri "${SWANCTL_URI}"
sleep 2

echo "=== Generating ESP traffic (ping) ==="
docker exec ipsec-client ping -c 5 10.10.0.20

echo "=== Dumping SA / XFRM state ==="
{
    echo "===== Client swanctl --list-sas ====="
    docker exec ipsec-client swanctl --list-sas --uri "${SWANCTL_URI}" || true
    echo
    echo "===== Server swanctl --list-sas ====="
    docker exec ipsec-server swanctl --list-sas --uri "${SWANCTL_URI}" || true
    echo
    echo "===== Client ip xfrm state ====="
    docker exec ipsec-client ip xfrm state || true
    echo
    echo "===== Client ip xfrm policy ====="
    docker exec ipsec-client ip xfrm policy || true
} > "${OUT_DIR}/06-sa-xfrm-state.txt"

sleep 1
docker exec ipsec-client pkill -INT tcpdump >/dev/null 2>&1 || true
sleep 2

if [ ! -s "${PCAP_FILE}" ]; then
    echo "ERROR: capture file missing or empty: ${PCAP_FILE}"
    exit 1
fi

echo "=== Decoding pcap with tshark ==="
tshark -r "${PCAP_FILE}" -q -z io,phs > "${OUT_DIR}/00-protocol-hierarchy.txt" 2>/dev/null || true

tshark -r "${PCAP_FILE}" -nn > "${OUT_DIR}/01-packet-summary.txt" 2>/dev/null || true

tshark -r "${PCAP_FILE}" -Y "isakmp.exchangetype == 34" -V > "${OUT_DIR}/02-ike-sa-init-verbose.txt" 2>/dev/null || true
tshark -r "${PCAP_FILE}" -Y "isakmp.exchangetype == 34" -x > "${OUT_DIR}/02-ike-sa-init-hex.txt" 2>/dev/null || true

tshark -r "${PCAP_FILE}" -Y "isakmp.exchangetype == 35" -V > "${OUT_DIR}/03-ike-auth-verbose.txt" 2>/dev/null || true
tshark -r "${PCAP_FILE}" -Y "isakmp.exchangetype == 35" -x > "${OUT_DIR}/03-ike-auth-hex.txt" 2>/dev/null || true

tshark -r "${PCAP_FILE}" -Y "isakmp.exchangetype == 36" -V > "${OUT_DIR}/03b-create-child-sa-verbose.txt" 2>/dev/null || true

tshark -r "${PCAP_FILE}" -Y "esp" -T fields \
    -e frame.number -e frame.len -e ip.src -e ip.dst -e esp.spi -e esp.sequence \
    > "${OUT_DIR}/04-esp-fields.txt" 2>/dev/null || true

tshark -r "${PCAP_FILE}" -Y "esp" -V > "${OUT_DIR}/04-esp-verbose.txt" 2>/dev/null || true

tshark -r "${PCAP_FILE}" -Y "isakmp" -T fields \
    -e frame.number -e isakmp.exchangetype -e isakmp.ispi -e isakmp.rspi \
    > "${OUT_DIR}/05-ike-spis.txt" 2>/dev/null || true

tshark -r "${PCAP_FILE}" -T json > "${OUT_DIR}/07-full-session.json" 2>/dev/null || true

{
    echo "===== PACKET COUNTS ====="
    echo -n "Total packets: "
    tshark -r "${PCAP_FILE}" -T fields -e frame.number 2>/dev/null | wc -l
    echo -n "IKE packets:   "
    tshark -r "${PCAP_FILE}" -Y "udp.port == 500 or udp.port == 4500" -T fields -e frame.number 2>/dev/null | wc -l
    echo -n "ESP packets:   "
    tshark -r "${PCAP_FILE}" -Y "esp" -T fields -e frame.number 2>/dev/null | wc -l
    echo
    echo "===== UNIQUE ESP SPIs ====="
    tshark -r "${PCAP_FILE}" -Y "esp" -T fields -e esp.spi 2>/dev/null | sort -u
} > "${OUT_DIR}/08-statistics.txt"

cp "${LAB_DIR}/logs/client-charon.log" "${OUT_DIR}/09-client-charon.log" 2>/dev/null || true
cp "${LAB_DIR}/logs/server-charon.log" "${OUT_DIR}/10-server-charon.log" 2>/dev/null || true

cat > "${OUT_DIR}/README.txt" <<'EOF'
IPsec Lab — learning capture set
================================

full-session.pcap          Raw IKE (UDP/500) + ESP (proto 50) capture from client eth0
00-protocol-hierarchy.txt  Protocol tree (which protocols appear)
01-packet-summary.txt      One-line list of every packet
02-ike-sa-init-verbose.txt Full decode of IKE_SA_INIT (plaintext, exchange type 34)
02-ike-sa-init-hex.txt     Hex dump of IKE_SA_INIT packets
03-ike-auth-verbose.txt    Decode of IKE_AUTH (encrypted payloads, exchange type 35)
03-ike-auth-hex.txt        Hex dump of IKE_AUTH packets
04-esp-fields.txt          ESP SPI / sequence / length per packet
04-esp-verbose.txt         ESP header decode (payload remains encrypted)
05-ike-proposals.txt       Negotiated IKE encryption / integrity / DH group
06-sa-xfrm-state.txt       swanctl SA dump + Linux XFRM keys/policies
07-full-session.json       Full tshark JSON (machine-readable)
08-statistics.txt          Packet counts and unique SPIs
09-client-charon.log       strongSwan initiator log (payload-level)
10-server-charon.log       strongSwan responder log (payload-level)

Read with:
  tshark -r full-session.pcap
  tshark -r full-session.pcap -Y "ikev2.exch_type == 34" -V

Bilingual walkthrough:
  docs/learning/ike-esp-messages.zh.md
  docs/learning/ike-esp-messages.en.md
EOF

echo ""
echo "=== DONE ==="
echo "  pcap:    ${PCAP_FILE}"
echo "  decoded: ${OUT_DIR}/"
ls -lh "${OUT_DIR}"
