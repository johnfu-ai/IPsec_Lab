# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

IPsec Lab demonstrates how IPsec tunnels are established between nodes using strongSwan with ECDSA certificate-based mutual authentication. Three Docker containers (client, server, capture) are connected via a Docker bridge network to simulate IPsec on a single WSL2 host.

## Running the Lab

### Prerequisites
```bash
# One-time: install Docker in WSL2
sudo scripts/install-docker.sh
newgrp docker
```

### Full automated run (builds, starts, captures, analyzes):
```bash
sudo scripts/docker-build.sh
```

### Manual step-by-step:
```bash
sudo scripts/pki-setup.sh       # Generate ECDSA-256 keys and certificates
docker compose build             # Build the IPsec lab image
docker compose up -d             # Start all 3 containers
docker exec ipsec-client swanctl --socket unix:///ipsec-lab/run/client/charon.vici --initiate --child esp-transport
docker exec ipsec-client swanctl --socket unix:///ipsec-lab/run/client/charon.vici --initiate --child esp-tunnel
docker exec ipsec-client ping -c 5 10.10.0.20
docker compose stop ipsec-capture  # Stop capture (flushes pcap)
docker compose down              # Clean up containers
```

## Architecture

- **3 Docker containers**: `ipsec-client` (10.10.0.10), `ipsec-server` (10.10.0.20), `ipsec-capture` (10.10.0.30)
- **Docker bridge network**: `ipsec-net` (10.10.0.0/24, gateway 10.10.0.1)
- **Capture container**: runs tcpdump on eth0 to observe all IKE/ESP traffic
- **Two CHILD_SAs**: transport mode (`esp-transport`) and tunnel mode (`esp-tunnel`) for comparison

## Key Technical Details

- Containers run with `--privileged` and `cap_add: [NET_ADMIN, SYS_MODULE]` for XFRM access
- Only `charon-systemd` is available (no standalone `charon`)
- strongSwan configs in `config/{client,server}/` are volume-mounted into containers
- PKI certs/keys are volume-mounted from `pki/` directory
- swanctl dir is symlinked from `${piddir}/swanctl/` to `config/{client,server}/swanctl/` at startup
- charon journal logging is disabled; filelog goes to `logs/{client,server}-charon.log`
- Packet captures written to `captures/` (shared volume)

## IKE/ESP Proposals

- IKE: `aes256-sha384-ecp256`
- ESP: `aes256gcm128-ecp256` (AEAD — no separate integrity algorithm)

## Certificate Identities

- CA: `CN=IPsec Lab Root CA`
- Server: `CN=ipsec-server.lab.local`, SAN `ip:10.10.0.20`, flag `serverAuth`
- Client: `CN=ipsec-client.lab.local`, SAN `ip:10.10.0.10`, flag `clientAuth`

## Book Layout (GitBook / Honkit)

This repo is also a GitBook (same family as `MACsec_Lab`): published title **IPsec 学习指南**. `SUMMARY.md` at the root is the single source of truth — chapter dirs `NN_topic/` each hold `README.md` (chapter opener), `N.M_slug.md` sections, and `summary.md` (chapter recap). `make book` / `make serve` run Honkit (`npm install` first; Node 18+).

- Honkit reads `.bookignore` (NOT the `ignore` key in `book.json`) — keep `docs/`, `scripts/`, `config/`, `CLAUDE.md` out of the published site; `captures/learning/` stays in (the book links to it).
- `gitbook-plugin-mermaid-2` needs `scripts/patch-mermaid-plugin.js` (npm `postinstall`) to work under Honkit 6. After a fresh `npm install`, verify the patch ran; verify rendering headlessly with `chromium --headless --dump-dom` and check for `data-processed="true"` (note: pages are `NN_topic/index.html`, not `README.html`).
- When adding a chapter/section: update `SUMMARY.md` first, then create files to match it exactly (titles verbatim).
- Style contract: Chinese prose, sections open with `## N.M`, mermaid only graph/flowchart/sequenceDiagram (gantt also used) with **English node labels and message text**, figure captions `图 X-N：`, chapter `summary.md` ends with the Issue/PR footer linking to `https://github.com/johnfu-ai/IPsec_Lab/issues` and `/pulls`.
