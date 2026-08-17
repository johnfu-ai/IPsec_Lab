#!/usr/bin/env bash
set -euo pipefail

ROLE="${ROLE:-shell}"
COMMAND="${1:-shell}"

echo "=== IPsec Lab Container ==="
echo "Role: ${ROLE}"
echo "Hostname: $(hostname)"
echo "IP: $(hostname -I 2>/dev/null || echo 'unknown')"
echo ""

mkdir -p /ipsec-lab/run/client /ipsec-lab/run/server /ipsec-lab/logs /ipsec-lab/captures

# charon-systemd 6.x ignores --conf and reads /etc/strongswan.conf.
# swanctl --load-all reads /etc/swanctl/.
install_strongswan() {
    local role="$1"
    cp "/ipsec-lab/config/${role}/strongswan.conf" /etc/strongswan.conf
    rm -rf /etc/swanctl
    ln -s "/ipsec-lab/config/${role}/swanctl" /etc/swanctl
    chmod 600 /ipsec-lab/config/${role}/swanctl/private/*.key 2>/dev/null || true
    mkdir -p "/ipsec-lab/run/${role}"
    rm -rf "/ipsec-lab/run/${role}/swanctl"
    ln -sfn "/ipsec-lab/config/${role}/swanctl" "/ipsec-lab/run/${role}/swanctl"
}

# Prefer the distro default /run/charon.vici (swanctl 6 has no --socket; it uses this URI)
vici_path() {
    local role="$1"
    if [ -S /run/charon.vici ]; then
        echo "/run/charon.vici"
    elif [ -S "/ipsec-lab/run/${role}/charon.vici" ]; then
        echo "/ipsec-lab/run/${role}/charon.vici"
    else
        echo ""
    fi
}

wait_for_vici() {
    local role="$1"
    local pid="$2"
    local sock=""
    for i in $(seq 1 40); do
        sock="$(vici_path "${role}")"
        if [ -n "${sock}" ]; then
            echo "${role} VICI socket ready: ${sock}" >&2
            echo "${sock}"
            return 0
        fi
        if ! kill -0 "${pid}" 2>/dev/null; then
            echo "ERROR: charon-systemd crashed" >&2
            cat "/ipsec-lab/logs/${role}-charon.log" 2>/dev/null | tail -40 >&2 || true
            exit 1
        fi
        sleep 0.5
    done
    echo "ERROR: ${role} VICI socket not created" >&2
    echo "  looked for /ipsec-lab/run/${role}/charon.vici and /run/charon.vici" >&2
    cat "/ipsec-lab/logs/${role}-charon.log" 2>/dev/null | tail -40 >&2 || true
    ls -la /run /ipsec-lab/run/"${role}" 2>/dev/null >&2 || true
    exit 1
}

case "${ROLE}" in
    server)
        echo "Starting charon-systemd as SERVER..."
        install_strongswan server
        /usr/sbin/charon-systemd --conf /ipsec-lab/config/server/strongswan.conf &
        CHARON_PID=$!
        SOCK="$(wait_for_vici server ${CHARON_PID})"
        echo "Loading server swanctl configuration..."
        swanctl --load-all --noprompt --uri "unix://${SOCK}" 2>&1
        echo ""
        echo "Server ready. IKE endpoint: 10.10.0.20 (UDP 500)"
        echo "Waiting for incoming IKE connections..."
        wait ${CHARON_PID}
        ;;

    client)
        echo "Starting charon-systemd as CLIENT..."
        install_strongswan client
        /usr/sbin/charon-systemd --conf /ipsec-lab/config/client/strongswan.conf &
        CHARON_PID=$!
        SOCK="$(wait_for_vici client ${CHARON_PID})"
        echo "Loading client swanctl configuration..."
        swanctl --load-all --noprompt --uri "unix://${SOCK}" 2>&1
        echo ""
        echo "Client ready."

        if [ "${COMMAND}" = "initiate" ]; then
            echo ""
            echo "=== Initiating IPsec tunnels ==="
            echo "--- Transport mode ---"
            swanctl --initiate --child esp-transport --uri "unix://${SOCK}" 2>&1
            sleep 2
            echo "--- Tunnel mode ---"
            swanctl --initiate --child esp-tunnel --uri "unix://${SOCK}" 2>&1
            sleep 2
            echo ""
            echo "=== SA Status ==="
            swanctl --list-sas --uri "unix://${SOCK}" 2>&1
            echo ""
            echo "=== Testing connectivity ==="
            ping -c 5 10.10.0.20 2>&1 || true
            echo ""
            echo "=== XFRM State ==="
            ip xfrm state 2>&1 | head -40
            echo ""
            echo "=== XFRM Policies ==="
            ip xfrm policy 2>&1 | head -20
        fi
        wait ${CHARON_PID}
        ;;

    capture)
        echo "Starting packet capture node..."
        if [ "${COMMAND}" = "capture" ]; then
            TIMESTAMP=$(date +%Y%m%d-%H%M%S)
            PCAP_FILE="/ipsec-lab/captures/full-session-${TIMESTAMP}.pcap"
            echo "Starting tcpdump on eth0..."
            echo "Filter: UDP 500, UDP 4500, ESP (proto 50)"
            echo "Output: ${PCAP_FILE}"
            tcpdump -i eth0 -w "${PCAP_FILE}" \
                "udp port 500 or udp port 4500 or proto 50" \
                -U 2>&1 &
            wait $!
        else
            exec /bin/bash
        fi
        ;;

    *)
        exec /bin/bash
        ;;
esac
