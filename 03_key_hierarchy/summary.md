## 本章小结

本章沿"SKEYSEED → 七把钥匙 → KEYMAT → XFRM 密钥"的派生链，把 IKE 的密钥体系走了一遍，并解释了 PFS 的准确含义。

### 1. 核心要点回顾

**SKEYSEED**：`prf(Ni | Nr, g^ir)`，由明文交换的 DH 公钥与两个随机数种出；私密性靠 ECDLP 数学保证而非加密。长期私钥只签名不加密，这是 PFS 的根基。

**七把钥匙**：SK_d（唯一跨层，派生 CHILD_SA）、SK_ei/er（IKE 加密，方向分开防反射）、SK_ai/ar（IKE 完整性）、SK_pi/pr（只在 AUTH 证明时掺料，绑定证书身份与本次会话）。

**KEYMAT**：`prf+(SK_d, Ni|Nr)`，按"发起方先取"切成每方向 36 字节（32 字节 AES-256 key + 4 字节 GCM salt），正是 `ip xfrm state` 里 `aead rfc4106(gcm(aes))` 后面的那串 hex。

**PFS**：CHILD_SA 自带 DH（CREATE_CHILD_SA 含 KE）时，密钥不挂靠 SK_d——SK_d 泄露不影响历史流量。实验室隧道 CHILD_SA 的 `/ECP_256` 尾巴即其痕迹。

### 2. 知识框架

```mermaid
graph TB
    subgraph "Chapter 3 framework"
    A["KEi/KEr + Ni/Nr (plaintext)"] --> B["SKEYSEED"]
    B --> C["7 keys: d, e*, a*, p*"]
    C --> D["SK_d -> KEYMAT"]
    D --> E["no-PFS: prf+(SK_d, Ni|Nr)"]
    D --> F["PFS: prf+(SK_d, g^ir'|Ni|Nr)"]
    E --> G["XFRM 36-byte aead key"]
    F --> G
    end

    C --> C1["direction split = anti-reflection"]
    F --> F1["tunnel child has /ECP_256 tail"]
```

图 3-2：第三章知识框架

### 3. 延伸思考

1. 若攻击者录制了全部流量并在五年后拿到足够算力破解 ECP-256，PFS 还剩多少意义？（提示：PFS 防的是密钥泄露，不是算法被破。）
2. 为什么 Ni/Nr 要参与 KEYMAT，而不全用新 DH 的输出？（提示：随机数的"新鲜"与 DH 的"难算"是两种不同保证。）
3. 在 Wireshark ESP 解密表里填 `06-sa-xfrm-state.txt` 的密钥前，先想：为什么 36 字节要写成 `key` + `salt` 两栏？

## 与后续章节的关联

- **后续章节深化**：[第四章](../04_ikev2/README.md)展开承载这条派生链的报文结构与交换流程
- **框架指导**：[6.3 节](../06_identity/6.3_auth_payload.md)用 SK_p 解释 AUTH 载荷；[8.2 节](../08_lifecycle/8.2_rekey.md)讲 rekey 时密钥链怎么滚动
- **动手路径**：[10.3 节](../10_lab/10.3_wireshark.md)把本章的密钥填进 Wireshark 解出第 7-16 帧

[第四章](../04_ikev2/README.md)将进入 IKEv2 协议本体：头部的每个字段、四种交换的分工，以及 SA/KE/Nonce/ID/CERT/AUTH/TS/Notify 一整排载荷的用途。

---

> 📝 **发现错误或有改进建议？** 欢迎提交 [Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) 或 [PR](https://github.com/johnfu-ai/IPsec_Lab/pulls)。
