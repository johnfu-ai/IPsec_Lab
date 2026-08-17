# IPsec Lab — Implementation Plan

## Architecture
Three Linux network namespaces connected via a bridge, simulating a shared LAN. The capture namespace monitors all traffic in promiscuous mode.

See [topology.md](topology.md) for network details.

## Implementation Sequence

1. **setup.sh** — Create namespaces, bridge, veth pairs, IPs, routes. Verify with ping.
2. **pki-setup.sh** — Generate CA, server, and client ECDSA-256 keys/certs using `pki` tool. Install into config dirs.
3. **start-ipsec.sh** — Start charon-systemd in each namespace with isolated piddir/VICI socket. Load swanctl configs.
4. **capture.sh** — Start tcpdump/tshark in the capture namespace.
5. **initiate-tunnel.sh** — Trigger IKE negotiation for both transport and tunnel mode CHILD_SAs.
6. **test-connectivity.sh** — Verify ESP tunnel, ping, check XFRM state.
7. **teardown.sh** — Stop daemons, remove namespaces and bridge. Preserves captures and logs.

## Key Design Decisions

- **Network namespaces over Docker**: Docker is unavailable in this WSL2 environment. Namespaces provide the same isolation without additional dependencies.
- **charon-systemd with filelog**: Only charon-systemd is installed. Journal logging is disabled since we run outside systemd; filelog is used instead.
- **Two CHILD_SAs (transport + tunnel)**: Both modes are configured so captures can compare the difference in encapsulation.
- **ECDSA-256 over RSA**: Smaller keys, faster operations, modern standard. ECP-256 DH group matches the certificate key type.
- **Bridge topology**: The capture node needs to observe all traffic between client and server. A bridge with promiscuous mode makes this straightforward.

## Verification
See the [troubleshooting guide](troubleshooting.md) for common issues.
