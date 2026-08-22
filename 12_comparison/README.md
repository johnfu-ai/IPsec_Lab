# 第十二章 与 MACsec / TLS / WireGuard 对比

IPsec 不是唯一的选择。网络工程师的加密工具箱里至少有四件常备：MACsec（链路层）、IPsec（网络层）、TLS（传输/应用层）、WireGuard（网络层新秀）。本章先给一张横向总表，再做三组对比（重点是与 MACsec——本丛书的另一册），最后给一套"怎么选、怎么叠"的决策方法。

本章主要内容包括：

- **12.1 四协议横向总表**：逐维度并置
- **12.2 IPsec vs MACsec**：一跳与端到端的分工
- **12.3 IPsec vs TLS 与 WireGuard**：层间选择与新旧网络层方案
- **12.4 怎么选：叠加使用**：决策树与三条原则

通过本章的学习，读者将能为一个具体需求选出（或组合出）正确的协议，并能说清每个选择的代价。

```mermaid
graph TB
    subgraph "the toolbox by layer"
    L2["MACsec<br/>one hop"]
    L3a["IPsec<br/>end-to-end, full-featured"]
    L3b["WireGuard<br/>end-to-end, minimal"]
    L4["TLS<br/>app identity + content"]
    end
    L2 -.->|"composable"| L3a
    L3a -.->|"composable"| L4
    L3b -.->|"alternative"| L3a
```
