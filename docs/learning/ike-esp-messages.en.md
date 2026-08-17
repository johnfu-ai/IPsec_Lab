# IPsec Message Walkthrough (English)

This walkthrough matches the live capture `captures/learning/full-session.pcap` (16 packets).
Client `10.10.0.10` initiates; server `10.10.0.20` responds. Authentication is ECDSA certificates. IKE proposal `aes256-sha384-ecp256`, ESP proposal `aes256gcm128`.

Start with `captures/learning/01-packet-summary.txt`, then read frame by frame.

The Chinese version is `docs/learning/ike-esp-messages.zh.md`.

---

## Session map

| Frame | Time | Direction | Protocol | Length | Meaning |
|---|---|---|---|---|---|
| 1 | 0.000 s | 10→20 | IKE_SA_INIT request | 314 | Cleartext: proposal + DH public key + nonce |
| 2 | 0.002 s | 20→10 | IKE_SA_INIT response | 347 | Cleartext: chosen proposal + DH public key + nonce + CERTREQ |
| 3 | 0.004 s | 10→20 | IKE_AUTH request | 982 | Encrypted: identity, cert, signature, first CHILD_SA (transport) |
| 4 | 0.007 s | 20→10 | IKE_AUTH response | 854 | Encrypted: server identity, cert, signature, chosen ESP |
| 5 | 2.102 s | 10→20 | CREATE_CHILD_SA request | 326 | Encrypted: second CHILD_SA in tunnel mode (with DH) |
| 6 | 2.104 s | 20→10 | CREATE_CHILD_SA response | 326 | Encrypted: tunnel-mode ESP agreed |
| 7–16 | 4.15–8.32 s | both | ESP | 154 each | Encrypted ping (tunnel-mode SPIs) |

IKE SPIs (constant for the whole IKE SA):

- Initiator SPI: `0b5e3816cace5b31`
- Responder SPI: `aff64ab3dfb2c767` (all zeros in frame 1; filled in from frame 2)

---

## Message 1 — IKE_SA_INIT request (cleartext)

**In the capture:** `tshark -r captures/learning/full-session.pcap -Y "isakmp.exchangetype == 34" -V`

- Transport: UDP **500 → 500**
- Exchange type: **34** (IKE_SA_INIT)
- Flags: Initiator + Request
- Message ID: 0
- Responder SPI is still `0000000000000000` (peer SPI unknown)

Payload order:

1. **SA / Proposal** — one proposal, four transforms:
   - ENCR: `ENCR_AES_CBC`, key length **256**
   - INTEG: `AUTH_HMAC_SHA2_384_192`
   - PRF: `PRF_HMAC_SHA2_384`
   - DH: `256-bit random ECP group (19)` (NIST P-256)
2. **KE** — client ECP-256 public value
3. **Ni (Nonce)** — `3979a485…a00a5cf4` (32-byte random)
4. Notify payloads: NAT detection, fragmentation, hash algorithms, redirect

**What this step does:** There is no shared key yet. Both sides agree on algorithms and exchange DH public keys plus nonces so they can derive IKE keys next. Private keys and SKEYSEED never appear on the wire.

---

## Message 2 — IKE_SA_INIT response (cleartext)

- UDP 500, exchange type 34, Flags: Response
- Responder SPI is now `aff64ab3dfb2c767`
- Selected proposal matches the request (single-proposal lab)
- **Nr:** `2dd280ab…bb7dcb0e`
- **CERTREQ:** please present a cert issued by `CN=IPsec Lab Root CA`

Both sides can now compute the DH shared secret and derive:

`SKEYSEED → SK_d, SK_ai/SK_ar, SK_ei/SK_er, SK_pi/SK_pr`

Every later IKE message (AUTH, CREATE_CHILD_SA) is encrypted with `SK_e*` and integrity-protected with `SK_a*`. From frame 3 onward, tshark can decode the IKE header but not CERT/AUTH/TS inside.

---

## Message 3 — IKE_AUTH request (encrypted)

**Visible in the pcap:** UDP **4500** (NAT-T encapsulation), IKE header, ciphertext blob.  
**Not visible in the pcap:** identities and certificates. Those are in `09-client-charon.log` / swanctl:

```
generating IKE_AUTH request 1
  [ IDi CERT N(INIT_CONTACT) CERTREQ IDr AUTH N(USE_TRANSP) SA TSi TSr ... ]
authentication of 'C=US, O=IPsec Lab, CN=ipsec-client.lab.local'
  with ECDSA_WITH_SHA256_DER successful
sending end entity cert "C=US, O=IPsec Lab, CN=ipsec-client.lab.local"
establishing CHILD_SA esp-transport
```

| Payload | Meaning |
|---|---|
| IDi | Initiator identity = client certificate full DN |
| CERT | Client ECDSA-256 certificate |
| IDr | Expected server identity |
| AUTH | ECDSA signature over this exchange with the client private key |
| N(USE_TRANSP) | Request **transport mode** |
| SA / TSi / TSr | ESP proposal `AES-GCM-16-256`, selectors `10.10.0.10/32 ↔ 10.10.0.20/32` |

The port switch 500 → 4500 happens because both sides sent NAT-detection notifies in SA_INIT. Even without NAT, strongSwan may still move to UDP encapsulation.

---

## Message 4 — IKE_AUTH response (encrypted)

After the server verifies the client signature and the lab CA chain:

```
parsed IKE_AUTH response 1 [ IDr CERT AUTH N(USE_TRANSP) SA TSi TSr ... ]
using trusted ca certificate "C=US, O=IPsec Lab, CN=IPsec Lab Root CA"
authentication of 'C=US, O=IPsec Lab, CN=ipsec-server.lab.local' successful
IKE_SA established
CHILD_SA esp-transport  SPI in=ce2ea3f8  out=cd2c65fa
selected proposal: ESP:AES_GCM_16_256
```

The IKE SA (control plane) and the **transport-mode** CHILD_SA (data plane) are now installed.

---

## Messages 5–6 — CREATE_CHILD_SA (encrypted, exchange type 36)

The second `swanctl --initiate --child esp-tunnel` does not repeat IKE_SA_INIT. It creates another CHILD_SA on the existing IKE SA:

```
generating CREATE_CHILD_SA request 2 [ SA No KE TSi TSr ]
selected proposal: ESP:AES_GCM_16_256/ECP_256
CHILD_SA esp-tunnel  SPI in=c33c7c08  out=c3648e95
```

Tunnel mode includes **ECP_256**: this CHILD_SA does its own DH (PFS). The transport CHILD_SA was created during IKE_AUTH and had no separate DH in the ESP proposal.

---

## Messages 7–16 — ESP (encrypted ping)

See `04-esp-fields.txt`.

| Direction | SPI | Sequence | Frame length |
|---|---|---|---|
| 10.10.0.10 → 10.10.0.20 | `0xc3648e95` | 1→5 | 154 |
| 10.10.0.20 → 10.10.0.10 | `0xc33c7c08` | 1→5 | 154 |

From `06-sa-xfrm-state.txt`:

- `0xc3648e95` = client **tunnel-mode** outbound SPI
- `0xc33c7c08` = client tunnel-mode inbound SPI
- Transport SPIs `cd2c65fa` / `ce2ea3f8` show 0 packets: ping matched the tunnel outbound policy

Sequence numbers 1 through 5 are the five ping round-trips (anti-replay counters).

**Without session keys you can read:** outer IP, SPI, sequence, length.  
**You cannot read:** ICMP echo, or the inner IP header (tunnel mode encrypts the original IP header too).

Session keys are in `06-sa-xfrm-state.txt` on the `aead rfc4106(gcm(aes))` lines — lab-only, for Wireshark ESP decryption.

Frame length 154 ≈ Ethernet 14 + outer IP 20 + ESP (SPI/seq/IV/ciphertext/ICV). The ciphertext holds inner IPv4 (20 bytes) + ICMP. Transport mode would be ~20 bytes smaller (no inner IP).

---

## Security properties (mapped onto these 16 packets)

| Goal | How it shows up here |
|---|---|
| Algorithm agreement | Frames 1–2 cleartext SA: AES-256-CBC + HMAC-SHA2-384 + ECP-256 |
| Forward secrecy | KE in frames 1–2; another KE in tunnel CHILD_SA frames 5–6 |
| Mutual authentication | CERT + ECDSA AUTH in frames 3–4 (ciphertext; see charon logs) |
| Data confidentiality | Frames 7–16 ESP AES-256-GCM; payload unreadable |
| Anti-replay | ESP sequence 1..5 increases monotonically |

---

## Suggested reading order

1. `01-packet-summary.txt` — the whole session in 16 lines  
2. `02-ike-sa-init-verbose.txt` — the only fully decodable IKE exchange  
3. `03-ike-auth-verbose.txt` — the encryption boundary (UDP 4500, header visible, body not)  
4. Search `IKE_AUTH` in `09-client-charon.log` — what is inside the ciphertext  
5. `04-esp-fields.txt` + `06-sa-xfrm-state.txt` — match SPIs to transport vs tunnel  
6. Open `full-session.pcap` in Wireshark and follow this table
