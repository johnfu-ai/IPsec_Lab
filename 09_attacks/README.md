# 第九章 攻击面分析

前八章站在设计者视角讲了每个机制"为什么这样设计"；本章换成攻击者视角，逐个重审：明文协商阶段送给对手什么、重放与降级有哪些入口、PSK 为什么是弱环、ESP 到底不加密什么。分析以参考抓包为实证材料——攻击面不是抽象清单，而是 pcap 里明明白白可见的字段。

本章主要内容包括：

- **9.1 威胁模型与安全目标**：先划清攻击者的能力边界，再谈攻击
- **9.2 IKE_SA_INIT：明文阶段暴露了什么**：以第 1-2 帧为对象的情报清点
- **9.3 重放与降级**：窗口裁决的静默性、弱提案的降级入口、DoS 面
- **9.4 PSK 的固有问题**：离线字典攻击与对称密钥的分发困境
- **9.5 泄露面总结：ESP 不加密什么**：流量分析的输入与防线分层

通过本章的学习，读者将能对一次 IPsec 部署做系统的攻击面清点，并知道每条暴露面的对应缓解。

```mermaid
graph TB
    A["threat model"] --> B["on-path: passive"]
    A --> C["on-path: active MITM"]
    A --> D["off-path"]
    B --> B1["traffic analysis<br/>(9.5)"]
    C --> C1["replay / downgrade<br/>(9.3)"]
    C --> C2["tamper = dropped<br/>by ICV"]
    D --> D1["mostly harmless<br/>if spoofing filtered"]
```
