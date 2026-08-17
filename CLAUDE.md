# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

IPsec Lab demonstrates how IPsec tunnels are established between nodes using strongSwan with ECDSA certificate-based mutual authentication. Three Linux network namespaces (client, server, capture) are connected via a bridge to simulate a network on a single WSL2 host.

## Running the Lab

All scripts require `sudo`. Run in this order:

```bash
sudo scripts/setup.sh           # Create namespaces, bridge, veth pairs
sudo scripts/pki-setup.sh       # Generate ECDSA-256 keys and certificates
sudo scripts/start-ipsec.sh     # Start charon-systemd in each namespace
sudo scripts/capture.sh full    # Start packet capture (ike|esp|full)
sudo scripts/initiate-tunnel.sh # Trigger IKE negotiation (transport + tunnel mode)
sudo scripts/test-connectivity.sh  # Verify ESP tunnel with ping
sudo scripts/teardown.sh        # Clean up everything
```

## Architecture

- **3 namespaces**: `ipsec-client` (10.10.0.10), `ipsec-server` (10.10.0.20), `ipsec-capture` (10.10.0.30)
- **Bridge**: `br-ipsec` (10.10.0.1) connects all three via veth pairs
- **Capture node**: promiscuous mode on `veth-m1` to observe all IKE/ESP traffic
- **Two CHILD_SAs**: transport mode (`esp-transport`) and tunnel mode (`esp-tunnel`) for comparison

## Key Technical Details

- Only `charon-systemd` is available (no standalone `charon`). Each namespace runs its own instance with isolated piddir and VICI socket.
- VICI sockets: `run/client/charon.vici` and `run/server/charon.vici`
- strongSwan configs live in `config/{client,server}/` — NOT in `/etc/strongswan/`
- charon journal logging is disabled; filelog goes to `logs/{client,server}-charon.log`
- XFRM state is per-namespace — SAs and policies are isolated
- PKI uses strongSwan's `/usr/bin/pki` tool, not OpenSSL

## IKE/ESP Proposals

- IKE: `aes256-sha384-ecp256`
- ESP: `aes256gcm128-ecp256` (AEAD — no separate integrity algorithm)

## Certificate Identities

- CA: `CN=IPsec Lab Root CA`
- Server: `CN=ipsec-server.lab.local`, SAN `ip:10.10.0.20`, flag `serverAuth`
- Client: `CN=ipsec-client.lab.local`, SAN `ip:10.10.0.10`, flag `clientAuth`

## Known WSL2 Issues

- AppArmor may block charon-systemd; may need `aa-disable /etc/apparmor.d/usr.sbin.charon-systemd`
- rp_filter can cause dropped packets; set to 0 in namespaces
- System strongswan service may conflict; stop and disable it before using lab scripts
