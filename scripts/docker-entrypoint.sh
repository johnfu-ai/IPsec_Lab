#!/usr/bin/env bash
set -euo pipefail

ROLE="${ROLE:-shell}"
COMMAND="${1:-shell}"

echo "=== IPsec Lab Container ==="
echo "Role: ${ROLE}"
echo "Hostname: $(hostname)"
echo "IP: $(hostname -I 2>/dev/null || echo 'unknown')"
echo ""

# Ensure directories exist
mkdir -p /ipsec-lab/run/client /ipsec-lab/run/server /ipsec-lab/logs /ipsec-lab/captures

case "${ROLE}" in
    server)
        echo "Starting charon-systemd as SERVER..."

        # Fix private key permissions
        chmod 600 /ipsec-lab/config/server/swanctl/private/*.key 2>/dev/null || true

        # Set up swanctl directory: strongSwan looks for swanctl config under ${piddir}/swanctl/
        # Our piddir is /ipsec-lab/run/server, so it expects /ipsec-lab/run/server/swanctl/
        rm -rf /ipsec-lab/run/server/swanctl
        ln -s /ipsec-lab/config/server/swanctl /ipsec-lab/run/server/swanctl

        # Start charon-systemd
        /usr/sbin/charon-systemd --conf /ipsec-lab/config/server/strongswan.conf &
        CHARON_PID=$!

        # Wait for VICI socket
        for i in $(seq 1 30); do
            if [ -S /ipsec-lab/run/server/charon.vici ]; then
                echo "Server VICI socket ready."
                break
            fi
            if ! kill -0 ${CHARON_PID} 2>/dev/null; then
                echo "ERROR: charon-systemd crashed"
                cat /ipsec-lab/logs/server-charon.log 2>/dev/null | tail -30
                exit 1
            fi
            sleep 0.5
        done

        if [ ! -S /ipsec-lab/run/server/charon.vici ]; then
            echo "ERROR: Server VICI socket not created"
            cat /ipsec-lab/logs/server-charon.log 2>/dev/null | tail -30
            exit 1
        fi

        # Load swanctl config
        echo "Loading server swanctl configuration..."
        swanctl --socket unix:///ipsec-lab/run/server/charon.vici --load-all --noprompt 2>&1
        echo ""
        echo "Server ready. IKE endpoint: 10.10.0.20 (UDP 500)"
        echo "Waiting for incoming IKE connections..."

        wait ${CHARON_PID}
        ;;

    client)
        echo "Starting charon-systemd as CLIENT..."

        # Fix private key permissions
        chmod 600 /ipsec-lab/config/client/swanctl/private/*.key 2>/dev/null || true

        # Set up swanctl directory
        rm -rf /ipsec-lab/run/client/swanctl
        ln -s /ipsec-lab/config/client/swanctl /ipsec-lab/run/client/swanctl

        # Start charon-systemd
        /usr/sbin/charon-systemd --conf /ipsec-lab/config/client/strongswan.conf &
        CHARON_PID=$!

        # Wait for VICI socket
        for i in $(seq 1 30); do
            if [ -S /ipsec-lab/run/client/charon.vici ]; then
                echo "Client VICI socket ready."
                break
            fi
            if ! kill -0 ${CHARON_PID} 2>/dev/null; then
                echo "ERROR: charon-systemd crashed"
                cat /ipsec-lab/logs/client-charon.log 2>/dev/null | tail -30
                exit 1
            fi
            sleep 0.5
        done

        if [ ! -S /ipsec-lab/run/client/charon.vici ]; then
            echo "ERROR: Client VICI socket not created"
            cat /ipsec-lab/logs/client-charon.log 2>/dev/null | tail -30
            exit 1
        fi

        # Load swanctl config
        echo "Loading client swanctl configuration..."
        swanctl --socket unix:///ipsec-lab/run/client/charon.vici --load-all --noprompt 2>&1
        echo ""
        echo "Client ready."

        # If command is "initiate", trigger the tunnels
        if [ "${COMMAND}" = "initiate" ]; then
            echo ""
            echo "=== Initiating IPsec tunnels ==="

            echo "--- Transport mode ---"
            swanctl --socket unix:///ipsec-lab/run/client/charon.vici \
                --initiate --child esp-transport 2>&1
            sleep 2

            echo "--- Tunnel mode ---"
            swanctl --socket unix:///ipsec-lab/run/client/charon.vici \
                --initiate --child esp-tunnel 2>&1
            sleep 2

            echo ""
            echo "=== SA Status ==="
            swanctl --socket unix:///ipsec-lab/run/client/charon.vici --list-sas 2>&1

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

        # Keep container running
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
            echo ""

            tcpdump -i eth0 -w "${PCAP_FILE}" \
                "udp port 500 or udp port 4500 or proto 50" \
                -U 2>&1 &
            CAPTURE_PID=$!

            echo "Capture running (PID: ${CAPTURE_PID})"

            wait ${CAPTURE_PID}
        else
            exec /bin/bash
        fi
        ;;

    *)
        exec /bin/bash
        ;;
esac
