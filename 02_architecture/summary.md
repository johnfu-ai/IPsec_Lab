## 本章小结

本章把 IPsec 拆成了"两大协议 + 两张内核表 + 两种模式"的骨架，后续章节的所有细节都能挂回这副骨架。

### 1. 核心要点回顾

**控制面与数据面**：IKEv2（用户态 charon，UDP 500/4500）负责协商并经 netlink 把 SA/SP 装进内核；ESP（内核 XFRM，IP 协议号 50）线速逐包加密。IKE SA 保护 IKE 自己，CHILD_SA 保护用户流量，一条 IKE SA 可以挂多条 CHILD_SA。

**SA 与 SPI**：SA = 算法 + 密钥 + 参数 + 生存期，是单向的——双向流量两对 SPI 各用各的密钥（`c3648e95` 出 / `c33c7c08` 入）。SPI 由接收方分配、明文出现在 ESP 头，是入站查表的钥匙。

**SADB 与 SPD**：策略（`ip xfrm policy`）按选择器决定哪些流量要保护，关联（`ip xfrm state`）按 SPI/reqid 决定怎么保护；没被策略命中的流量就是明文。SA 计数是判断流量走向的最硬证据。

**两种模式**：传输模式保留原 IP 头明文、开销小；隧道模式把整个原包加密进新头，内层 Next Header=4。实验室两种都装了，ping 命中隧道——因为策略优先级，SA 装上不等于流量会走。

### 2. 知识框架

```mermaid
graph TB
    subgraph "Chapter 2 framework"
    A["IKEv2 control plane"] --> B["SADB: spi, key, mode, reqid"]
    A --> C["SPD: selectors, dir, priority"]
    C --> D["packet path: policy match?"]
    D --> E["XFRM ESP encrypt"]
    B --> E
    E --> F["transport: keep IP header<br/>tunnel: eat whole packet"]
    end

    F --> F1["tunnel won by priority,<br/>5 packets vs 0"]
```

图 2-2：第二章知识框架

### 3. 延伸思考

1. 如果把两条 child 的选择器改成不重叠（传输模式只匹配 `udp 500`），ping 会怎么走？SPD 查表的顺序还能从 `priority` 里读出什么？
2. 出站 SA 的 `replay-window 0`、入站 SA 的 `replay-window 32`——为什么窗口只对入站有意义？
3. 你的生产环境里，"SA 建立了但流量明文走"要怎么第一时间发现？（提示：SA 计数与防火墙计数对账）

## 与后续章节的关联

- **后续章节深化**：[第三章](../03_key_hierarchy/README.md)回答"SADB 里那把 36 字节的 aead 密钥从哪来"
- **框架指导**：[第五章](../05_wire_format/README.md)把 mode=tunnel 落到 154 字节的逐字节算术；[第八章](../08_lifecycle/README.md)讲 SA 的生存期与 reqid 在 rekey 中的作用
- **动手路径**：[10.4 节](../10_lab/10.4_xfrm.md)是在容器里亲手查这两张表的操作手册

[第三章](../03_key_hierarchy/README.md)将深入密钥体系：SKEYSEED 如何从 DH 与 Nonce 种出、七把 SK_* 钥匙各自的用途，以及 ESP 的 KEYMAT 为什么"不含 PFS"与"含 PFS"有本质差别。

---

> 📝 **发现错误或有改进建议？** 欢迎提交 [Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) 或 [PR](https://github.com/johnfu-ai/IPsec_Lab/pulls)。
