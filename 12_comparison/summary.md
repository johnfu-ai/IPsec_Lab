## 本章小结

本章把 IPsec 放回工具箱：四协议总表、与 MACsec/TLS/WireGuard 的三组对比、叠加决策法。

### 1. 核心要点回顾

**总表**：四协议按层分布（L2/L3/L3'/L4+），三个分化点——保护范围（一跳 vs 端到端）、身份层次（机器 vs 应用/域名）、可配置性 vs 可审计性（协商灵活 vs 固定套件砍攻击面）。

**vs MACsec**：一跳 vs 端到端是拓扑级差异；密钥体系是分发模型（SAK 由 Key Server 发）vs 派生模型（两端各自算），后者带来方向隔离与 PFS；MACsec 隐藏"加密流量存在"，IPsec 指纹明显；叠加（城域+ WAN）是标准组合。

**vs TLS/WireGuard**：与 TLS 是分工不是替代（网络层全覆盖无身份语义 vs 应用身份与端到端语义）；与 WireGuard 是同层之争（万能协商/证书/策略 vs 极简固定/公钥对/AllowedIPs），决策看对端异构性与运维模型，不看 5% 吞吐。

**怎么选**：按"威胁触摸哪一层"选层；叠加时每层要有独立存在理由；运维模型决定成败。三个组合范式：城域+WAN、网络层+应用层、管理通道隔离。

### 2. 知识框架

```mermaid
graph TB
    subgraph "Chapter 12 framework"
    A["4-protocol matrix"] --> B["vs MACsec: hop vs end-to-end"]
    A --> C["vs TLS: layer division"]
    A --> D["vs WireGuard: configurability"]
    B & C & D --> E["choosing: threat layer,<br/>independent reason per layer,<br/>ops model"]
    E --> F["composable paradigms"]
    end
```

图 12-2：第十二章知识框架

### 3. 延伸思考

1. 你的组织里现在跑着几层加密？每层说得出"独立存在理由"吗？哪层是纯粹的性能税？
2. 若明天要接一个只支持 IKEv1 的老对端，你的选择清单会怎么变？（提示：13.1 的演进史。）
3. 把 12.4.1 的决策树套到你最近的一个项目上，走一遍——结论与你实际做的一致吗？不一致的原因是技术还是组织？

## 与后续章节的关联

- **后续章节深化**：[第十三章](../13_standards/README.md)回看这套工具箱是怎么演进来的——IKEv1→v2、AH→ESP、协商的现代化
- **框架指导**：[11.3 节](../11_deployments/11.3_stack_with_macsec.md)是范式一的工程细节；[9.5 节](../09_attacks/9.5_leaks_summary.md)的分层防御图是本章叠加思想的安全学底座
- **动手路径**：姊妹仓库 MACsec_Lab 的第十二章从对侧写了同一张总表——对读互验

[第十三章](../13_standards/README.md)将梳理标准演进：IKEv1 到 v2 的设计教训、算法与扩展的现代化（AEAD、ECP、分片、后量子），以及 strongSwan/libreswan/XFRM 的实现生态。

---

> 📝 **发现错误或有改进建议？** 欢迎提交 [Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) 或 [PR](https://github.com/johnfu-ai/IPsec_Lab/pulls)。
