## 本章小结

本章作为全书的开篇，回答了"IPsec 是什么、为什么需要它、边界在哪里、本书如何验证"四个问题，为后续深入学习奠定了认知基础。

### 1. 核心要点回顾

**明文 IP 的风险**：路径上任何人可嗅探、篡改、重放、欺骗原生 IP 流量，且不需要攻破任何密码学；应用层加密覆盖不全，网络层一次性解决才是出路。

**网络栈中的位置**：IPsec 工作在网络层，控制面（UDP 500/4500 上的 IKEv2）与数据面（IP 协议号 50 的 ESP）两个平面划分清楚；对应用完全透明，IKE 只谈密钥不承载数据。

**能力边界**：提供机密性、完整性、数据源认证、抗重放、PFS 与自动密钥管理；不提供链路层可见性保护、流量分析抵抗、端用户身份与可用性。隧道模式下外层 IP 头、SPI、帧长依然明文。

**可验证的实验室**：16 帧参考 pcap + 字段级 tshark 解码 + swanctl/XFRM 状态 + charon 载荷级日志构成三层证据链；数据面是 XFRM 打出来的真 ESP，不是合成帧。

### 2. 知识框架

下面是本章的核心逻辑结构。

```mermaid
graph TB
    subgraph "Chapter 1 framework"
    A["Plaintext IP risks"] --> B["Network-layer answer<br/>IKEv2 + ESP"]
    B --> C["Position: two planes<br/>UDP 500/4500 vs proto 50"]
    B --> D["Scope: provides vs not"]
    C --> E["The lab: pcap + decodes + XFRM"]
    D --> E
    end

    A --> A1["sniff / tamper / replay / spoof"]
    B --> B1["per-packet encryption + authentication"]
    D --> D1["outer header still visible"]
    E --> E1["16 frames, kernel-backed ESP"]
```

图 1-1：第一章知识框架

### 3. 延伸思考

1. 你的网络里，哪些跨机房/跨分支流量今天仍以明文走公网或专线？如果开 IPsec，保护点放在主机还是网关？
2. 隧道模式把内层 IP 头也加密了——那"包长泄露"还剩多少信息量？padding 能弥补吗？
3. 如果只能选一个论断去实验室验证，你会选明文分界（SA_INIT vs AUTH）、两种模式（SPI 命中）还是身份认证（charon 日志）？为什么？

## 与后续章节的关联

- **后续章节深化**：[第二章](../02_architecture/README.md)拆开体系结构（IKE/ESP、SA/SPI、SADB/SPD、两种模式）
- **框架指导**：[第五章](../05_wire_format/README.md)把两个平面的承诺落到逐字节；[第九章](../09_attacks/README.md)把"不提供"一列展开为攻击面
- **动手路径**：[第十章](../10_lab/README.md)是实验室完整操作手册

[第二章](../02_architecture/README.md)将深入体系结构：SA 如何用 SPI 标识、内核的两张表怎么决定"哪些包加密、用哪把钥匙"，以及传输/隧道两种模式对报文的实际影响。

---

> 📝 **发现错误或有改进建议？** 欢迎提交 [Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) 或 [PR](https://github.com/johnfu-ai/IPsec_Lab/pulls)。
