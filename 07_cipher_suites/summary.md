## 本章小结

本章把"算法协商"从 SA 载荷的四变换讲到 AEAD 的内部纪律，并落成三张可抄的速查表。

### 1. 核心要点回顾

**IKE 四件套**：AES-256-CBC（载荷加密）+ HMAC-SHA2-384-192（完整性）+ HMAC-SHA2-384（PRF）+ ECP-256（DH）。控制面求稳：兼容皮实的 CBC+HMAC；有效强度 ≈128 位（受 DH 制约）。

**ESP 的 AEAD**：AES-256-GCM-16 一次调用同时给保密与认证（CTR 加密 + GHASH 认证）；无 INTEG 变换不是漏配。两条军规：nonce（salt‖IV）永不重复；SPI/序号作 AAD 只认证不加密。`aead rfc4106(gcm(aes)) … 128` 一行浓缩全部参数。

**三处对账**：明文 SA 载荷（想要什么）→ charon `selected proposal`（选成了什么）→ swanctl/xfrm（装成什么）。三种拼写必须一致；`/ECP_256` 后缀 = PFS 痕迹。

**选择速查**：IKE `aes256-sha384-ecp256`、ESP `aes256gcm128-ecp256` 是现代缺省；三条红线：不上弱算法提案、不碰 GCM nonce 纪律、不手工复用密钥。

### 2. 知识框架

```mermaid
graph TB
    subgraph "Chapter 7 framework"
    A["IKE suite: CBC+HMAC+PRF+ECP<br/>control plane, robust"] --> C["SK_d bridge"]
    B["ESP suite: AEAD GCM<br/>data plane, fast"] --> C
    C --> D["negotiation trail:<br/>SA payload -> selected -> xfrm"]
    D --> E["cheatsheet + red lines"]
    end
```

图 7-2：第七章知识框架

### 3. 延伸思考

1. 把 ESP 从 GCM-128 换成 GCM-64：吞吐会显著变化吗？什么部署里这个取舍值得？
2. IKE 的 INTEG 与 PRF 为什么可以同用一个哈希而互不削弱？（提示：HMAC 的密钥分离。）
3. 如果对端只支持 `aes-sha1-modp1024`，你的选择是妥协、升级对端还是拒绝？依据是什么？

## 与后续章节的关联

- **后续章节深化**：[第八章](../08_lifecycle/README.md)讲套件协商好之后 SA 活多久、怎么换
- **框架指导**：[9.3 节](../09_attacks/9.3_replay_downgrade.md)里弱算法提案正是降级攻击的载体；[13.2 节](../13_standards/13.2_modernization.md)讲 RFC 8221 的推荐演进
- **动手路径**：改 `esp_proposals` 后重跑 [10.2 节](../10_lab/10.2_full_run.md)，对照 `selected proposal` 行验证

[第八章](../08_lifecycle/README.md)将进入 SA 生命周期：时间参数怎么读、rekey 与 reauth 的差别、抗重放窗口的裁决，以及保活与判死机制。

---

> 📝 **发现错误或有改进建议？** 欢迎提交 [Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) 或 [PR](https://github.com/johnfu-ai/IPsec_Lab/pulls)。
