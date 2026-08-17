# IKEv2 Protocol Analysis

## Overview

IKEv2 (Internet Key Exchange version 2), defined in RFC 7296, is the protocol used to negotiate IPsec Security Associations (SAs). It operates in two phases:

1. **IKE_SA_INIT** — Unencrypted exchange to establish the IKE SA (shared keys for encrypting subsequent messages)
2. **IKE_AUTH** — Encrypted exchange to authenticate both parties and create the first CHILD_SA (the IPsec/ESP tunnel)

## IKE_SA_INIT Exchange

### Message 1: SA_INIT Request (Client → Server)

| Payload | Description |
|---|---|
| SAi | Security Association proposals — lists acceptable cryptographic algorithms for the IKE SA |
| KEi | Key Exchange payload — client's Diffie-Hellman public value (ECP-256 in this lab) |
| Ni | Nonce — random number from the client |

**SA Proposals in this lab:**
- Encryption: AES-256-CBC
- Integrity: SHA-384
- DH Group: ECP-256 (Elliptic Curve Diffie-Hellman over P-256)
- PRF: HMAC-SHA-384 (implicit from integrity algorithm)

### Message 2: SA_INIT Response (Server → Client)

| Payload | Description |
|---|---|
| SAr | Selected SA proposal — the server's chosen algorithm set |
| KEr | Key Exchange payload — server's DH public value |
| Nr | Nonce — random number from the server |
| [CERTREQ] | Optional: certificate request, indicating the server wants the client to present a certificate |

**Key Derivation after SA_INIT:**
Both sides compute the shared DH secret, then derive:
- `SKEYSEED = prf(Ni | Nr, g^ir)` — the seed for all subsequent key material
- From SKEYSEED, seven keys are derived:
  - `SK_d` — key for deriving CHILD_SA key material
  - `SK_ai` / `SK_ar` — authentication keys (initiator/responder)
  - `SK_ei` / `SK_er` — encryption keys (initiator/responder)
  - `SK_pi` / `SK_pr` — identity protection keys (initiator/responder)

All IKE_AUTH messages are encrypted and integrity-protected with these keys.

## IKE_AUTH Exchange

### Message 3: IKE_AUTH Request (Client → Server, encrypted)

| Payload | Description |
|---|---|
| IDi | Initiator identity — `CN=ipsec-client.lab.local` |
| AUTH | Authentication data — ECDSA signature over the IKE exchange, proving possession of the private key |
| CERT | Client's X.509 certificate (ECDSA-256, signed by the lab CA) |
| SA | CHILD_SA proposals — ESP algorithms for the IPsec tunnel |
| TSi | Traffic Selector initiator — `10.10.0.10/32` |
| TSr | Traffic Selector responder — `10.10.0.20/32` |

**ECDSA Signature Verification:**
The AUTH payload contains an ECDSA signature computed over:
```
MAC(SK_pi | IDi | ... | SAi1 | ... | Ni | Nr)
```
The server verifies this signature using the public key from the client's CERT payload, confirming the client holds the private key corresponding to the certificate.

### Message 4: IKE_AUTH Response (Server → Client, encrypted)

| Payload | Description |
|---|---|
| IDr | Responder identity — `CN=ipsec-server.lab.local` |
| AUTH | Authentication data — server's ECDSA signature |
| CERT | Server's X.509 certificate (ECDSA-256, signed by the lab CA) |
| SA | Selected CHILD_SA proposal |
| TSi | Confirmed traffic selector initiator |
| TSr | Confirmed traffic selector responder |

After this exchange, both parties have:
- Authenticated each other via ECDSA certificates
- Verified certificate chains against the shared CA
- Established a CHILD_SA with agreed ESP parameters

## CHILD_SA Creation

The CHILD_SA keys are derived from `SK_d` and the nonces:
```
KEYMAT = prf+(SK_d, Ni | Nr)
```

For AES-256-GCM with 128-bit ICV (AEAD), the key material provides:
- Encryption key: 256 bits (for AES-256-GCM)
- Salt/nonce: typically 4 bytes per ESP packet

## Observing in Captures

Using tshark display filters:
```bash
# All IKEv2 packets
tshark -r capture.pcap -Y "ikev2"

# SA_INIT only (exchange type 34)
tshark -r capture.pcap -Y "ikev2.exch_type == 34"

# IKE_AUTH only (exchange type 35)
tshark -r capture.pcap -Y "ikev2.exch_type == 35"

# SA proposals
tshark -r capture.pcap -Y "ikev2" -T fields -e ikev2.proposal

# Certificates
tshark -r capture.pcap -Y "ikev2.cert" -T fields -e ikev2.cert

# Nonces
tshark -r capture.pcap -Y "ikev2.nonce" -T fields -e ikev2.nonce
```

## Security Properties

| Property | How IKEv2 Achieves It |
|---|---|
| Confidentiality | IKE_AUTH messages encrypted with SK_ei/SK_er (AES-256) |
| Integrity | All IKE messages integrity-protected with SK_ai/SK_ar (SHA-384) |
| Authentication | ECDSA signatures verified against X.509 certificates |
| Forward Secrecy | DH key exchange (ECP-256) ensures past sessions cannot be decrypted if long-term keys are compromised |
| Replay Protection | Nonces (Ni, Nr) and sequence numbers prevent replay attacks |
