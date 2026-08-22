# 第三章 密钥体系：从 SKEYSEED 到 ESP 密钥

第二章末尾留下的问题：SADB 里那把 36 字节的 `aead rfc4106(gcm(aes))` 密钥从哪来？本章沿密钥的派生链一路向上回答：ESP 密钥来自 CHILD_SA 的 KEYMAT，KEYMAT 来自 SK_d，SK_d 来自 SKEYSEED，而 SKEYSEED 种在 IKE_SA_INIT 那两帧明文交换的 DH 公钥与 Nonce 里。这条链上每一环都在抓包或日志里有对应物，是全书"可验证"属性最强的一章。

本章主要内容包括：

- **3.1 SKEYSEED：一切 IKE 密钥的种子**：`prf(Ni | Nr, g^ir)` 的输入、输出与安全性依据
- **3.2 七把钥匙：SK_d / SK_e* / SK_a* / SK_p***：每把钥匙保护什么、为什么收发方向要分开
- **3.3 CHILD_SA 密钥材料：KEYMAT 的派生与切分**：`prf+(SK_d, Ni | Nr)` 如何变成 ESP 的 key + salt
- **3.4 PFS：CREATE_CHILD_SA 里的第二次 DH**：隧道 CHILD_SA 为什么自带 ECP-256

通过本章的学习，读者将能够对照 pcap 的 KE/Nonce 载荷与 XFRM 密钥，说清楚"从明文交换到内核密钥"的完整推导，并理解 PFS 防的是什么。

```mermaid
graph TB
    A["IKE_SA_INIT (plaintext)<br/>KEi/KEr + Ni/Nr"] --> B["g^ir via ECP-256"]
    B --> C["SKEYSEED = prf(Ni|Nr, g^ir)"]
    C --> D1["SK_d"]
    C --> D2["SK_ai / SK_ar"]
    C --> D3["SK_ei / SK_er"]
    C --> D4["SK_pi / SK_pr"]
    D1 --> E["KEYMAT = prf+(SK_d, Ni|Nr)"]
    D1 -->|"with KE in CREATE_CHILD_SA"| F["KEYMAT' = prf+(SK_d, g^ir' | Ni|Nr)"]
    E --> G["ESP key + salt<br/>(into XFRM)"]
    F --> G

    style C fill:#c8e6c9
    style G fill:#a5d6a7
```
