# 附录 D：学习抓包导读

`captures/learning/` 是全书证据链的物理载体：一份 16 帧 pcap 加一套 tshark 解码产物与双方日志。本附录是这批文件的地图与关键摘录——离线阅读（不跑 Docker）时按此索引。

## D.1 文件总表

| 文件 | 生成命令（还原用） | 内容 | 正文引用 |
|---|---|---|---|
| `full-session.pcap` | 容器内 tcpdump | 16 帧原始抓包 | 全书 |
| `00-protocol-hierarchy.txt` | `tshark -q -z io,phs` | 协议层级树 | 1.2 |
| `01-packet-summary.txt` | `tshark -nn` | 每帧一行总表 | 5.6 |
| `02-ike-sa-init-verbose.txt` | `-Y exchangetype==34 -V` | 明文交换逐字段（376 行） | 5.2 |
| `02-ike-sa-init-hex.txt` | `… -x` | 同上十六进制 | 5.2 |
| `03-ike-auth-verbose.txt` | `-Y exchangetype==35 -V` | 密文外层（停在 Encrypted Data） | 5.3 |
| `03-ike-auth-hex.txt` | `… -x` | 同上十六进制 | 5.3 |
| `03b-create-child-sa-verbose.txt` | `-Y exchangetype==36 -V` | 第二条 CHILD_SA 外层 | 5.4 |
| `04-esp-fields.txt` | `-Y esp -T fields` | SPI/序号/帧长表 | 5.5 |
| `04-esp-verbose.txt` | `-Y esp -V` | ESP 头解码（密文不展开） | 5.5 |
| `05-ike-spis.txt` | `-Y isakmp -T fields` | 每帧 IKE SPI 对 | 4.1 |
| `06-sa-xfrm-state.txt` | swanctl + ip xfrm | SA/策略/密钥（含演示密钥） | 2.2/2.3/3.3 |
| `07-full-session.json` | `-T json` | 机器可读全量 | — |
| `08-statistics.txt` | 计数脚本 | 帧数与唯一 SPI | 5.6 |
| `09-client-charon.log` | 卷挂载拷贝 | 发起方载荷级日志 | 5.3/6.4 |
| `10-server-charon.log` | 同上 | 响应方载荷级日志 | 6.2 |

## D.2 关键摘录

### D.2.1 会话总表（01-packet-summary.txt）

```
 1  0.000000  10.10.0.10 → 10.10.0.20  ISAKMP 314 IKE_SA_INIT MID=00 Initiator Request
 2  0.001625  10.10.0.20 → 10.10.0.10  ISAKMP 347 IKE_SA_INIT MID=00 Responder Response
 3  0.004383  10.10.0.10 → 10.10.0.20  ISAKMP 982 IKE_AUTH     MID=01 Initiator Request
 4  0.006898  10.10.0.20 → 10.10.0.10  ISAKMP 854 IKE_AUTH     MID=01 Responder Response
 5  2.102469  10.10.0.10 → 10.10.0.20  ISAKMP 326 CREATE_CHILD_SA MID=02 Initiator Request
 6  2.103770  10.10.0.20 → 10.10.0.10  ISAKMP 326 CREATE_CHILD_SA MID=02 Responder Response
 7  4.153636  10.10.0.10 → 10.10.0.20  ESP    154 (SPI=0xc3648e95) seq=1
 …
16  8.316881  10.10.0.20 → 10.10.0.10  ESP    154 (SPI=0xc33c7c08) seq=5
```

### D.2.2 明文分界（02 vs 03）

```
02-ike-sa-init-verbose.txt（第 1 帧可完整读出）：
    Initiator SPI: 0b5e3816cace5b31
    Exchange type: IKE_SA_INIT (34)
    Payload: SA → Proposal → 4 Transforms（ENCR_AES_CBC/SHA2-384/PRF/ECP-256）
    Payload: Key Exchange (34) … 65 字节公钥
    Payload: Nonce … 32 字节
    Payload: Notify ×5（NAT 探测/分片/签名哈希/重定向）

03-ike-auth-verbose.txt（第 3 帧到此为止）：
    User Datagram Protocol, Src Port: 4500, Dst Port: 4500
    UDP Encapsulation of IPsec Packets — Non-ESP Marker
    Exchange type: IKE_AUTH (35)
    Payload: Encrypted and Authenticated (46)
        Initialization Vector: 14242772…
        Encrypted Data
```

### D.2.3 密文内部（09-client-charon.log）

```
generating IKE_AUTH request 1 [ IDi CERT N(INIT_CONTACT) CERTREQ IDr AUTH
                                N(USE_TRANSP) SA TSi TSr N(MOBIKE_SUP) … ]
authentication of 'C=US, O=IPsec Lab, CN=ipsec-client.lab.local' (myself)
  with ECDSA_WITH_SHA256_DER successful
using trusted ca certificate "C=US, O=IPsec Lab, CN=IPsec Lab Root CA"
CHILD_SA esp-transport{1} established with SPIs ce2ea3f8_i cd2c65fa_o
selected proposal: ESP:AES_GCM_16-256
generating CREATE_CHILD_SA request 2 [ SA No KE TSi TSr ]
CHILD_SA esp-tunnel{2} established with SPIs c33c7c08_i c3648e95_o
selected proposal: ESP:AES_GCM_16-256/ECP_256
```

（同一文件更早处保留着两次 `N(AUTH_FAILED)` 失败现场——[6.4 节](../06_identity/6.4_dn_matching.md)的排障素材。）

### D.2.4 内核账本（06-sa-xfrm-state.txt）

```
proto esp spi 0xc3648e95 reqid 1 mode tunnel        ← 出站隧道
	aead rfc4106(gcm(aes)) 0xfa22…4ff 128           ← 36 字节演示密钥
	anti-replay context: seq 0x0, oseq 0x5, bitmap 0x00000000
proto esp spi 0xc33c7c08 reqid 1 mode tunnel        ← 入站隧道
	replay-window 32
	anti-replay context: seq 0x5, oseq 0x0, bitmap 0x0000001f
proto esp spi 0xcd2c65fa reqid 1 mode transport     ← 出站传输（计数 0）
proto esp spi 0xce2ea3f8 reqid 1 mode transport     ← 入站传输（计数 0）
```

## D.3 阅读路线（与 5.6.4 同源，附文件级入口）

1. `01-packet-summary.txt` → 认脸
2. `02-ike-sa-init-verbose.txt` + `02-…-hex.txt` 并排 → 建立字段感
3. `03-ike-auth-verbose.txt` → 看密文分界，再开 `09-client-charon.log` 搜 `IKE_AUTH`
4. `03b-create-child-sa-verbose.txt` → 对称的 326×2
5. `04-esp-fields.txt` + `06-sa-xfrm-state.txt` → SPI/模式/计数三方对账
6. Wireshark 打开 `full-session.pcap`，按 [10.3](../10_lab/10.3_wireshark.md) 填 ESP 解密表解出内层

## D.4 重新生成

```bash
make generate     # = ./scripts/generate-learning-artifacts.sh
# 需要：docker（当前用户在 docker 组）+ 宿主机 tshark
```

产物覆盖式更新——新的 SPI/密钥/证书，同样的 16 帧故事。

## D.5 安全提示（重申）

`06-sa-xfrm-state.txt` 的 aead 密钥、pcap 里的全部密文，对持有本仓库的人**没有秘密**。演示材料，克隆即泄露；不要用于任何真实网络。

---

> 📝 **发现错误或有改进建议？** 欢迎提交 [Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) 或 [PR](https://github.com/johnfu-ai/IPsec_Lab/pulls)。
