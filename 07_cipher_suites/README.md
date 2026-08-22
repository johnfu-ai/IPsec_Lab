# 第七章 密码套件与协商

一次 IPsec 会话谈了两轮算法：IKE SA 一轮（CBC+HMAC+PRF+DH 四件套）、每条 CHILD_SA 一轮（AEAD 一件套 + 可选 DH）。本章解释每一件的选择逻辑：为什么 IKE 用 AES-CBC 而 ESP 用 AES-GCM、AEAD 与"加密+认证"的差别到底在哪、协商结果在抓包与内核状态里读哪几行，最后给一份可直接抄的选择速查。

本章主要内容包括：

- **7.1 IKE 套件：aes256-sha384-ecp256**：四类变换的职责与取值理由
- **7.2 ESP 套件：AES-256-GCM（AEAD）**：一把钥匙同时做保密与认证的原理
- **7.3 协商在抓包里怎么看**：从 SA 载荷到 swanctl 输出的对账方法
- **7.4 选择速查**：给不同部署形态的推荐组合

通过本章的学习，读者将能够读懂 swanctl 的 proposal 语法、解释 `ESP:AES_GCM_16-256/ECP_256` 的每个字段，并为自己的部署选择合适的套件。

```mermaid
graph TB
    subgraph "IKE suite (control plane)"
    A1["ENCR: AES-CBC-256"] --- A2["INTEG: HMAC-SHA2-384"]
    A2 --- A3["PRF: HMAC-SHA2-384"]
    A3 --- A4["DH: ECP-256"]
    end
    subgraph "ESP suite (data plane)"
    B1["AEAD: AES-256-GCM-16"] --- B2["DH: ECP-256 (optional PFS)"]
    end
    A4 -->|"SK_d bridges the two"| B1
```
