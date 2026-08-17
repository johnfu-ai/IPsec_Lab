# ESP Protocol Analysis

## Overview

ESP (Encapsulating Security Payload), defined in RFC 4303, provides confidentiality, data origin authentication, integrity, and anti-replay protection for IP packets. In this lab, ESP carries the encrypted data after IKEv2 establishes the Security Association.

## ESP Packet Format

```
 0                   1                   2                   3
 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|               Security Parameters Index (SPI)                 |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|                      Sequence Number                          |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|                    Payload Data (variable)                    |
|                                                               |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|                     Padding (0-255 bytes)                     |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
| Pad Length    | Next Header   |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|         Integrity Check Value (ICV)                          |
|               (variable, 16 bytes for GCM-128)               |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
```

| Field | Size | Description |
|---|---|---|
| SPI | 4 bytes | Identifies the SA (Security Association). Different SPIs for each direction. |
| Sequence Number | 4 bytes | Anti-replay counter, increments per packet. |
| Payload Data | variable | Encrypted content — depends on mode (see below). |
| Padding | 0-255 bytes | Aligns to cipher block size and hides payload length. |
| Pad Length | 1 byte | Number of padding bytes. |
| Next Header | 1 byte | Protocol number of the payload (e.g., 4 for IPv4-in-IPv4 in tunnel mode). |
| ICV | 16 bytes | Integrity Check Value — for AES-256-GCM, this is the 128-bit authentication tag. |

## Transport Mode vs Tunnel Mode

### Transport Mode

The ESP header is inserted after the original IP header. Only the payload (e.g., ICMP, TCP) is encrypted; the original IP header remains visible.

```
Original packet:
[ IP header ][ ICMP payload ]

Transport mode ESP packet:
[ IP header ][ ESP header ][ encrypted ICMP payload ][ ESP trailer ][ ICV ]
```

In captures, you can observe:
- The original source/destination IP addresses are visible in the clear
- The Next Header field indicates the encapsulated protocol (e.g., 1 for ICMP)
- Only the ICMP payload and ESP trailer are encrypted

### Tunnel Mode

The entire original IP packet is encrypted and encapsulated within a new IP header with ESP.

```
Original packet:
[ IP header ][ ICMP payload ]

Tunnel mode ESP packet:
[ New IP header ][ ESP header ][ encrypted: original IP header + ICMP payload ][ ESP trailer ][ ICV ]
```

In captures, you can observe:
- Only the outer IP header is visible (source/dest are the tunnel endpoints)
- The inner IP header and all payload data are encrypted
- The Next Header field is 4 (IP-in-IP), indicating the decrypted payload is a complete IP packet

### Comparison in Captures

| Aspect | Transport Mode | Tunnel Mode |
|---|---|---|
| Outer IP header | Original (10.10.0.10 → 10.10.0.20) | Same tunnel endpoints |
| Inner IP header | Not present (payload directly follows ESP) | Encrypted inside ESP payload |
| Payload visibility | Only ICMP data encrypted | Everything encrypted including original IPs |
| Next Header | Protocol of payload (ICMP=1) | IPv4-in-IPv4 (4) |
| Packet size | Smaller (no inner IP header) | Larger (inner IP header adds 20 bytes) |

## AES-256-GCM (AEAD)

This lab uses AES-256-GCM with a 128-bit ICV as the ESP cipher. GCM is an AEAD (Authenticated Encryption with Associated Data) algorithm, meaning it provides both encryption and integrity in a single operation.

Key properties:
- **Encryption**: AES-256 in GCM (Galois/Counter Mode) — counter mode encryption for confidentiality
- **Authentication**: GHASH (Galois field multiplication) produces a 128-bit authentication tag
- **Associated Data**: The ESP header (SPI + Sequence Number) is authenticated but not encrypted
- **Nonce**: Constructed from the SPI (4 bytes) and a per-packet salt (4 bytes from key material)

AEAD eliminates the need for a separate HMAC integrity algorithm — the ICV field is the GCM authentication tag.

## SPI Lifecycle

1. **IKE_AUTH exchange**: Both sides agree on the CHILD_SA parameters
2. **Outbound SPI**: Each side generates a local SPI and sends it to the peer in the SA payload
3. **Inbound SPI**: Received from the peer during IKE_AUTH
4. **SPI in captures**: Each direction uses a different SPI. You'll see two distinct SPI values in a bidirectional capture.

Inspect with:
```bash
ip netns exec ipsec-client ip xfrm state
# Look for: spi 0xXXXXXX
```

## Anti-Replay

- Each outbound packet increments the Sequence Number (starting at 1)
- The receiver maintains a sliding window (32 packets by default)
- Packets with sequence numbers outside the window or already seen are dropped
- In captures, you can observe monotonically increasing sequence numbers

## XFRM State Inspection

The Linux XFRM framework stores SA and policy state. Inside each namespace:

```bash
# Show all SAs
ip netns exec ipsec-client ip xfrm state

# Show all policies
ip netns exec ipsec-client ip xfrm policy

# Show SA statistics (byte/packet counters)
ip netns exec ipsec-client ip xfrm state stat
```

Key fields in `ip xfrm state`:
- `spi` — Security Parameters Index
- `reqid` — Request ID linking SA to policy
- `mode` — transport or tunnel
- `proto` — esp
- `auth` / `enc` — algorithm and key length
- `src` / `dst` — tunnel endpoint addresses
- `sel src` / `sel dst` — traffic selectors

## Observing in Captures

```bash
# All ESP packets
tshark -r capture.pcap -Y "esp"

# ESP SPI values
tshark -r capture.pcap -Y "esp" -T fields -e esp.spi

# ESP sequence numbers
tshark -r capture.pcap -Y "esp" -T fields -e esp.sequence

# ESP payload length
tshark -r capture.pcap -Y "esp" -T fields -e esp.pad_length

# Combined: show SPI, sequence, length per ESP packet
tshark -r capture.pcap -Y "esp" -T fields -e ip.src -e ip.dst -e esp.spi -e esp.sequence -e frame.len
```

Note: ESP payloads are encrypted — tshark cannot decode the inner content without the session keys. To decrypt ESP in Wireshark, you would need to add the IKE/ESP keys via Edit → Preferences → Protocols → ISAKMP → IKEv2 Decryption Table.
