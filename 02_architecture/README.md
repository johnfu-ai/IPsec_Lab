# 第二章 体系结构：两大协议与两张内核表

第一章说 IPsec "用 IKEv2 谈、用 ESP 干"。本章把这句话拆成可操作的结构：谈判的产物叫 SA，SA 用 SPI 标识、装在内核的 SADB 里；哪些流量要保护由 SPD 决定；保护的形态分传输与隧道两种模式。这四件事拼起来，就是 IPsec 体系结构的全部骨架——后面所有协议细节都挂在这副骨架上。

本章主要内容包括：

- **2.1 IKE 与 ESP：控制面与数据面**：两个协议各自的职责、端口与协议号、为什么这样分工
- **2.2 安全关联与 SPI：一把钥匙一个方向**：SA 的字段、SPI 的单向性、IKE SA 与 CHILD_SA 的层级
- **2.3 SADB 与 SPD：XFRM 的两张表**：Linux 内核如何决定"这个包用不用加密、用哪把钥匙"
- **2.4 传输模式与隧道模式**：两种封装对报文的实际影响，以及实验室里"建了没用上"的传输模式

通过本章的学习，读者将能够在 `ip xfrm state` / `ip xfrm policy` 的输出里指认每一个概念，并解释一次 ping 为什么命中隧道 SA 而不是传输 SA。

```mermaid
graph TB
    A["IKEv2 daemon<br/>charon, user space"] -->|"netlink: install SA/SP"| B["Kernel XFRM<br/>SADB + SPD"]
    B -->|"match policy, encrypt"| C["ESP packets<br/>proto 50"]
    A -->|"negotiate on UDP 500/4500"| D["peer IKEv2"]

    style A fill:#c8e6c9
    style B fill:#a5d6a7
```
