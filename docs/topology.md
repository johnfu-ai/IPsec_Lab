# IPsec Lab — Network Topology

## Diagram

```
  +------------------+       +------------------+       +------------------+
  |  ipsec-client    |       |  ipsec-server    |       |  ipsec-capture   |
  |  namespace       |       |  namespace       |       |  namespace       |
  |                  |       |                  |       |                  |
  |  veth-c1         |       |  veth-s1         |       |  veth-m1         |
  |  10.10.0.10/24   |       |  10.10.0.20/24   |       |  10.10.0.30/24   |
  +--------+---------+       +--------+---------+       +--------+---------+
           |                          |                          |
      veth-c0                    veth-s0                    veth-m0
           |                          |                          |
           +----------+---------------+--------------------------+
                      |
              +-------+--------+
              |  br-ipsec      |
              |  (bridge)      |
              |  10.10.0.1/24  |
              +----------------+

  Traffic Flow:
  1. Client initiates IKE_SA to 10.10.0.20 (server) on UDP 500
  2. IKE negotiation establishes IPsec SA (ESP)
  3. ESP-encrypted data flows between client <-> server
  4. Capture node sees all frames on the bridge (promiscuous mode)
```

## IP Addressing

| Node | Namespace | Interface | IP Address | Role |
|---|---|---|---|---|
| Bridge | (host) | br-ipsec | 10.10.0.1/24 | Layer 2 forwarding |
| Client | ipsec-client | veth-c1 | 10.10.0.10/24 | IKE initiator |
| Server | ipsec-server | veth-s1 | 10.10.0.20/24 | IKE responder |
| Capture | ipsec-capture | veth-m1 | 10.10.0.30/24 | Passive monitor |

## Veth Pair Mappings

| Host-side | Namespace-side | Namespace | Bridge port |
|---|---|---|---|
| veth-c0 | veth-c1 | ipsec-client | yes |
| veth-s0 | veth-s1 | ipsec-server | yes |
| veth-m0 | veth-m1 | ipsec-capture | yes |

## Routing

Each namespace has a default route via the bridge gateway:
```
default via 10.10.0.1 dev veth-XX
```

## Traffic Selectors

| CHILD_SA | Mode | Local TS | Remote TS |
|---|---|---|---|
| esp-transport | transport | 10.10.0.10/32 | 10.10.0.20/32 |
| esp-tunnel | tunnel | 10.10.0.10/32 | 10.10.0.20/32 |

## Capture

The capture namespace interface `veth-m1` operates in promiscuous mode. Since all three veth pairs are bridge ports, the capture node sees every frame between client and server — including IKE (UDP 500/4500) and ESP (IP protocol 50).
