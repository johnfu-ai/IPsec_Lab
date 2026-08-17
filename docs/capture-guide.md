# Packet Capture Guide

## Starting a Capture

All captures run inside the `ipsec-capture` namespace on interface `veth-m1`.

```bash
# Full session (IKE + ESP)
sudo scripts/capture.sh full

# IKE negotiation only
sudo scripts/capture.sh ike

# ESP traffic only
sudo scripts/capture.sh esp
```

## Stopping a Capture

```bash
sudo kill $(cat run/capture.pid)
```

## Manual Capture with tcpdump

```bash
# Full session
sudo ip netns exec ipsec-capture tcpdump -i veth-m1 \
    -w captures/manual-session.pcap \
    "udp port 500 or udp port 4500 or proto 50"

# IKE only
sudo ip netns exec ipsec-capture tcpdump -i veth-m1 \
    -w captures/ike-only.pcap \
    "udp port 500 or udp port 4500"

# ESP only
sudo ip netns exec ipsec-capture tcpdump -i veth-m1 \
    -w captures/esp-only.pcap \
    "proto 50"
```

## Manual Capture with tshark

```bash
# Full session with real-time decode
sudo ip netns exec ipsec-capture tshark -i veth-m1 \
    -f "udp port 500 or udp port 4500 or proto 50"
```

## Recommended Capture Workflow

1. Start capture **before** initiating the tunnel — you need to catch the IKE_SA_INIT exchange
2. Run `sudo scripts/initiate-tunnel.sh` in another terminal
3. Run `sudo scripts/test-connectivity.sh` to generate ESP traffic
4. Stop the capture
5. Analyze the `.pcap` file

## Analyzing Captures

### Basic overview
```bash
tshark -r captures/full-session.pcap
```

### Display Filters

| Filter | Shows |
|---|---|
| `ikev2` | All IKEv2 packets |
| `esp` | All ESP packets |
| `ikev2.exch_type == 34` | IKE_SA_INIT exchange |
| `ikev2.exch_type == 35` | IKE_AUTH exchange |
| `ikev2.cert` | Certificate payloads |
| `ikev2.sa` | SA proposal payloads |
| `udp.port == 500` | IKE on standard port |
| `udp.port == 4500` | IKE with NAT-T |
| `proto 50` | ESP packets |

### Extracting specific fields
```bash
# IKE proposals
tshark -r captures/full-session.pcap -Y "ikev2.sa" -T fields \
    -e ikev2.proposal.encr -e ikev2.proposal.integ -e ikev2.proposal.dh

# ESP SPI and sequence
tshark -r captures/full-session.pcap -Y "esp" -T fields \
    -e ip.src -e ip.dst -e esp.spi -e esp.sequence

# Certificate subjects
tshark -r captures/full-session.pcap -Y "ikev2.cert" -T fields \
    -e x509sat.printableString
```

### Comparing Transport vs Tunnel Mode

```bash
# Filter ESP packets and show outer IP header + ESP details
tshark -r captures/full-session.pcap -Y "esp" -T fields \
    -e ip.src -e ip.dst -e esp.spi -e frame.len

# Transport mode packets are smaller (no inner IP header overhead)
# Tunnel mode packets are ~20 bytes larger (inner IP header is encrypted inside)
```

## Opening Captures in Wireshark GUI

The `.pcap` files can be opened in Wireshark on the Windows host:

1. Navigate to `\\wsl$\<distro-name>\home\john\IPsec_Lab\captures\` in Windows Explorer
2. Open the `.pcap` file with Wireshark

## Decrypting ESP in Wireshark

To view decrypted ESP payloads, you need the session keys. These can be extracted from strongSwan:

```bash
# Enable IKE/ESP key logging in strongswan.conf (add under charon section):
# charon {
#     ...
#     plugins {
#         ...
#         updown {
#             load = yes
#         }
#     }
# }

# Alternatively, use swanctl to dump SA details
swanctl --socket /home/john/IPsec_Lab/run/client/charon.vici --list-sas
```

In Wireshark: Edit → Preferences → Protocols → ISAKMP → IKEv2 Decryption Table. Add the SPI and keys from the SA dump.
