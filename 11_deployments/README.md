# 第十一章 真实世界部署

实验室把 IPsec 压缩成两个容器；真实世界要考虑内核版本、证书轮换、NAT、高可用与监控。本章把实验室拓扑放大：先讲 Linux 上的完整技术栈，再过三种典型场景，然后演示与 MACsec 的叠加形态，最后给一份可勾选的运维清单。

本章主要内容包括：

- **11.1 Linux 全栈：strongSwan 与 XFRM**：从容器到 systemd 服务的生产化差异
- **11.2 典型场景：站点间、远程接入与云内加密**：三种拓扑的设计要点
- **11.3 与 MACsec 叠加：两层加密的分工**：城域以太 + WAN 的组合拳
- **11.4 运维清单**：上线前与日常巡检的可勾选列表

通过本章的学习，读者将能把实验室配置改造成生产可用的部署，并知道每个场景里最容易翻车的三件事。

```mermaid
graph TB
    subgraph "deployment shapes"
    A["site-to-site<br/>GW <-> GW tunnel"]
    B["remote access<br/>road warrior <-> GW"]
    C["cloud transit<br/>VPC <-> DC"]
    end
    A & B & C --> D["common stack:<br/>charon + XFRM + PKI"]
    D --> E["this lab's configs<br/>are the seed"]
```
