# IPsec Lab — Network Topology

## Diagram

```
  +------------------+       +------------------+       +------------------+
  |  ipsec-client    |       |  ipsec-server    |       |  ipsec-capture   |
  |  container       |       |  container       |       |  container       |
  |                  |       |                  |       |                  |
  |  eth0            |       |  eth0            |       |  eth0            |
  |  10.10.0.10/24   |       |  10.10.0.20/24   |       |  10.10.0.30/24   |
  +--------+---------+       +--------+---------+       +--------+---------+
           |                          |                          |
           +----------+---------------+--------------------------+
                      |
              +-------+--------+
              |  ipsec-net     |
              |  (Docker bridge|
              |   network)     |
              |  10.10.0.1/24  |
              +----------------+

  Traffic Flow:
  1. Client initiates IKE_SA to 10.10.0.20 (server) on UDP 500
  2. IKE negotiation establishes IPsec SA (ESP)
  3. ESP-encrypted data flows between client <-> server
  4. Capture container sees all frames on the shared bridge
```

## IP Addressing

| Node | Container | Interface | IP Address | Role |
|---|---|---|---|---|
| Gateway | Docker bridge | ipsec-net | 10.10.0.1/24 | Layer 2 forwarding |
| Client | ipsec-client | eth0 | 10.10.0.10/24 | IKE initiator |
| Server | ipsec-server | eth0 | 10.10.0.20/24 | IKE responder |
| Capture | ipsec-capture | eth0 | 10.10.0.30/24 | Passive monitor |

## Container Capabilities

| Container | Capabilities | Privileged | Reason |
|---|---|---|---|
| ipsec-client | NET_ADMIN, SYS_MODULE | yes | XFRM state/policy management |
| ipsec-server | NET_ADMIN, SYS_MODULE | yes | XFRM state/policy management |
| ipsec-capture | NET_ADMIN, NET_RAW | yes | Packet capture (tcpdump) |

## Traffic Selectors

| CHILD_SA | Mode | Local TS | Remote TS |
|---|---|---|---|
| esp-transport | transport | 10.10.0.10/32 | 10.10.0.20/32 |
| esp-tunnel | tunnel | 10.10.0.10/32 | 10.10.0.20/32 |

## Capture

The capture container runs tcpdump on its eth0 interface. Since all three containers are on the same Docker bridge network, the capture container can see broadcast/multicast traffic. For full unicast visibility, Docker's bridge operates like a switch — the capture container will see traffic addressed to it plus broadcast traffic. To see all IKE/ESP traffic between client and server, we may need to use `tc` mirroring or run capture on the Docker bridge host interface.

**Alternative**: If capture misses some unicast frames, run tcpdump on the host against the Docker bridge interface:
```bash
sudo tcpdump -i br-<bridge-id> -w captures/full-session.pcap "udp port 500 or udp port 4500 or proto 50"
```
Find the bridge interface with: `docker network inspect ipsec-net | grep Bridge`
