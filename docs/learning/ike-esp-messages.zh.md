# IPsec 报文解读（中文）

本文对照实抓文件 `captures/learning/full-session.pcap`（共 16 包）。
客户端 `10.10.0.10` 发起，服务端 `10.10.0.20` 响应。认证方式为 ECDSA 证书。IKE 提案 `aes256-sha384-ecp256`，ESP 提案 `aes256gcm128`。

建议先看 `captures/learning/01-packet-summary.txt`，再按帧号往下读。

---

## 会话总览

| 帧 | 时间 | 方向 | 协议 | 长度 | 含义 |
|---|---|---|---|---|---|
| 1 | 0.000 s | 10→20 | IKE_SA_INIT 请求 | 314 | **明文**：算法提案 + DH 公钥 + Nonce |
| 2 | 0.002 s | 20→10 | IKE_SA_INIT 响应 | 347 | **明文**：选定提案 + DH 公钥 + Nonce + CERTREQ |
| 3 | 0.004 s | 10→20 | IKE_AUTH 请求 | 982 | **密文**：身份、证书、签名、第一条 CHILD_SA（传输模式） |
| 4 | 0.007 s | 20→10 | IKE_AUTH 响应 | 854 | **密文**：服务端身份、证书、签名、选定的 ESP |
| 5 | 2.102 s | 10→20 | CREATE_CHILD_SA 请求 | 326 | **密文**：第二条 CHILD_SA（隧道模式，带 DH） |
| 6 | 2.104 s | 20→10 | CREATE_CHILD_SA 响应 | 326 | **密文**：隧道模式 ESP 谈妥 |
| 7–16 | 4.15–8.32 s | 双向 | ESP | 各 154 | 加密后的 ping（走隧道模式 SPI） |

整条 IKE SA 的 SPI（后面每条 IKE 都带这两把）：

- 发起方 SPI：`0b5e3816cace5b31`
- 响应方 SPI：`aff64ab3dfb2c767`（第 1 帧还是全 0，从第 2 帧起填上）

---

## 报文 1 — IKE_SA_INIT 请求（明文）

**抓包里看：** `tshark -r captures/learning/full-session.pcap -Y "isakmp.exchangetype == 34" -V`

- 传输：UDP **500 → 500**
- 交换类型：**34**（IKE_SA_INIT）
- 标志：Initiator + Request
- Message ID：0
- 响应方 SPI 仍是 `0000000000000000`（还不知道对端 SPI）

载荷顺序：

1. **SA / Proposal** — 一套提案、四个变换：
   - ENCR：`ENCR_AES_CBC`，密钥长度 **256**
   - INTEG：`AUTH_HMAC_SHA2_384_192`
   - PRF：`PRF_HMAC_SHA2_384`
   - DH：`256-bit random ECP group (19)`（NIST P-256）
2. **KE** — 客户端的 ECP-256 公钥
3. **Ni（Nonce）** — `3979a485…a00a5cf4`（32 字节随机数）
4. Notify：NAT 探测、分片、哈希算法、重定向能力

**这一步在干什么：** 还没有共享密钥。双方先选定算法，再交换 DH 公钥和随机数，用来派生 IKE 密钥。私钥和 SKEYSEED 不会出现在网上。

---

## 报文 2 — IKE_SA_INIT 响应（明文）

- UDP 500，交换类型 34，Flags：Response
- 响应方 SPI 变为 `aff64ab3dfb2c767`
- 选定的提案与请求一致（本实验只有一套提案）
- **Nr：** `2dd280ab…bb7dcb0e`
- **CERTREQ：** 请出示由 `CN=IPsec Lab Root CA` 签发的证书

两边此时都能算出 DH 共享秘密，并派生：

`SKEYSEED → SK_d, SK_ai/SK_ar, SK_ei/SK_er, SK_pi/SK_pr`

之后所有 IKE（AUTH、CREATE_CHILD_SA）都用 `SK_e*` 加密、`SK_a*` 做完整性。从第 3 帧起，tshark 只能解 IKE 头，看不到里面的 CERT/AUTH/流量选择器。

---

## 报文 3 — IKE_AUTH 请求（密文）

**pcap 里能看见：** UDP **4500**（NAT-T 封装）、IKE 头、密文块。  
**pcap 里看不见：** 身份和证书。这些在 `09-client-charon.log` / swanctl 里：

```
generating IKE_AUTH request 1
  [ IDi CERT N(INIT_CONTACT) CERTREQ IDr AUTH N(USE_TRANSP) SA TSi TSr ... ]
authentication of 'C=US, O=IPsec Lab, CN=ipsec-client.lab.local'
  with ECDSA_WITH_SHA256_DER successful
sending end entity cert "C=US, O=IPsec Lab, CN=ipsec-client.lab.local"
establishing CHILD_SA esp-transport
```

| 载荷 | 含义 |
|---|---|
| IDi | 发起方身份 = 客户端证书完整 DN |
| CERT | 客户端 ECDSA-256 证书 |
| IDr | 期望的服务端身份 |
| AUTH | 用客户端私钥对本次交换做的 ECDSA 签名 |
| N(USE_TRANSP) | 请求 **传输模式** |
| SA / TSi / TSr | ESP 提案 `AES-GCM-16-256`，选择器 `10.10.0.10/32 ↔ 10.10.0.20/32` |

端口从 500 切到 4500，是因为 SA_INIT 里双方都发了 NAT 探测 Notify。即使没有 NAT，strongSwan 仍可能改走 UDP 封装。

---

## 报文 4 — IKE_AUTH 响应（密文）

服务端验完客户端签名和实验室 CA 链之后：

```
parsed IKE_AUTH response 1 [ IDr CERT AUTH N(USE_TRANSP) SA TSi TSr ... ]
using trusted ca certificate "C=US, O=IPsec Lab, CN=IPsec Lab Root CA"
authentication of 'C=US, O=IPsec Lab, CN=ipsec-server.lab.local' successful
IKE_SA established
CHILD_SA esp-transport  SPI in=ce2ea3f8  out=cd2c65fa
selected proposal: ESP:AES_GCM_16_256
```

IKE SA（控制面）和 **传输模式** CHILD_SA（数据面）都已装上。

---

## 报文 5–6 — CREATE_CHILD_SA（密文，交换类型 36）

第二次 `swanctl --initiate --child esp-tunnel` 不会再走 IKE_SA_INIT，而是在已有 IKE SA 上再建一条 CHILD_SA：

```
generating CREATE_CHILD_SA request 2 [ SA No KE TSi TSr ]
selected proposal: ESP:AES_GCM_16_256/ECP_256
CHILD_SA esp-tunnel  SPI in=c33c7c08  out=c3648e95
```

隧道模式带了 **ECP_256**：这条 CHILD_SA 自己再做一次 DH（PFS）。传输模式那条是在 IKE_AUTH 里建的，ESP 提案里没有单独的 DH。

---

## 报文 7–16 — ESP（加密的 ping）

见 `04-esp-fields.txt`。

| 方向 | SPI | 序号 | 帧长 |
|---|---|---|---|
| 10.10.0.10 → 10.10.0.20 | `0xc3648e95` | 1→5 | 154 |
| 10.10.0.20 → 10.10.0.10 | `0xc33c7c08` | 1→5 | 154 |

对照 `06-sa-xfrm-state.txt`：

- `0xc3648e95` = 客户端 **隧道模式** 出站 SPI
- `0xc33c7c08` = 客户端隧道模式入站 SPI
- 传输模式 SPI `cd2c65fa` / `ce2ea3f8` 计数为 0：ping 命中了隧道出站策略

序号 1 到 5 对应 5 次 ping 往返（防重放计数器）。

**没有会话密钥时能读到：** 外层 IP、SPI、序号、长度。  
**读不到：** ICMP echo，以及内层 IP 头（隧道模式会把原始 IP 头一起加密）。

会话密钥在 `06-sa-xfrm-state.txt` 的 `aead rfc4106(gcm(aes))` 行里——仅供本实验用 Wireshark 解密 ESP。

帧长 154 ≈ 以太网 14 + 外层 IP 20 + ESP（SPI/序号/IV/密文/ICV）。密文里是内层 IPv4（20 字节）+ ICMP。传输模式大约少 20 字节（没有内层 IP）。

---

## 安全属性（对照这 16 包）

| 目标 | 在这次抓包里怎么体现 |
|---|---|
| 算法协商 | 第 1–2 帧明文 SA：AES-256-CBC + HMAC-SHA2-384 + ECP-256 |
| 前向保密 | 第 1–2 帧的 KE；隧道 CHILD_SA 第 5–6 帧再做一次 KE |
| 双向认证 | 第 3–4 帧的 CERT + ECDSA AUTH（密文；细节看 charon 日志） |
| 数据保密 | 第 7–16 帧 ESP AES-256-GCM，载荷不可读 |
| 防重放 | ESP 序号 1..5 单调递增 |

---

## 建议阅读顺序

1. `01-packet-summary.txt` — 16 行看完全程  
2. `02-ike-sa-init-verbose.txt` — 唯一能完整解码的 IKE 交换  
3. `03-ike-auth-verbose.txt` — 加密分界（UDP 4500，头可见、体不可见）  
4. 在 `09-client-charon.log` 里搜 `IKE_AUTH` — 密文里面是什么  
5. `04-esp-fields.txt` + `06-sa-xfrm-state.txt` — 用 SPI 区分传输/隧道  
6. 用 Wireshark 打开 `full-session.pcap`，对照上表
