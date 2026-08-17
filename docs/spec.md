# IPsec Lab — Specification

## Project Name
IPsec Lab

## Purpose
Demonstrate how IPsec tunnels are established between nodes on a single WSL2 host, using strongSwan with ECDSA certificate-based mutual authentication. The lab provides observable IKEv2 negotiation and ESP-encrypted data transfer, with packet captures for protocol analysis.

## Scope
- IKEv2 negotiation (SA_INIT + IKE_AUTH exchanges)
- ESP in both transport and tunnel mode
- ECDSA-256 certificate-based mutual authentication
- Packet capture and protocol analysis

## Requirements

### Software
| Component | Version | Notes |
|---|---|---|
| Ubuntu | 26.04 LTS | WSL2 |
| strongSwan | 6.0.4 | charon-systemd, swanctl, pki |
| tshark | 4.6.4 | Wireshark CLI capture |
| tcpdump | 4.99.6 | Fallback capture tool |
| OpenSSL | 3.5.5 | Available but pki tool is primary |
| Linux kernel | 6.6.87+ | XFRM support required |

### Privileges
All scripts require `sudo` for network namespace operations, charon daemon management, and packet capture.

### Kernel Support
- XFRM (transform) framework: `/proc/net/xfrm_stat` must exist
- Network namespaces: `ip netns` support
- Virtual Ethernet: veth pair support
- Bridge: `br-ipsec` creation

## Constraints
- Single host (WSL2), no Docker
- Three simulated nodes via Linux network namespaces
- No hardware security modules or HSMs
- Educational/demo purposes only — not production-grade configuration

## Deliverables
1. Working IPsec tunnel (transport + tunnel mode) between client and server namespaces
2. ECDSA-256 PKI chain: CA → server cert, CA → client cert
3. Packet captures of IKE negotiation and ESP traffic in `/captures/`
4. Protocol analysis documents for IKEv2 and ESP in `/docs/`
5. Repeatable automation scripts in `/scripts/`
