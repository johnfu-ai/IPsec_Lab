## 本章小结

本章把实验室放大成生产部署：Linux 全栈、三种场景、与 MACsec 的叠加、四组运维清单。

### 1. 核心要点回顾

**Linux 全栈**：systemd 服务 + charon + XFRM + 可选网卡卸载；strongSwan 5→6 的三条硬差异（DN 严格匹配、`--uri` 取代 `--socket`、`--conf` 被忽略）升级必测；证书运维四件事（私钥保护、自动轮换、吊销策略、CA 层级）。

**三种场景**：站点间（网段选择器、内网不重叠、DPD+hold）；远程接入（对端地址未知、CP 载荷分虚拟 IP、split tunnel）；云内（VGW 提案交集、安全组必须放 ESP——云上第一大工单）。差别全在选择器与身份编排。

**与 MACsec 叠加**：城域一跳（L2）+ WAN 端到端（L3），观测面被切成两个互不完整的片段；要点是 MTU 叠加一次算清、密钥体系独立、排障按层切。

**运维清单**：配置面（弱算法/DN/PFS/DPD/选择器/MTU/防火墙/rp_filter）、密钥面（0600/轮换/吊销/演示密钥清零）、巡检（SA 对账、selected proposal 一致性、xfrm_stat、证书到期）、监控五指标、应急预案四条。

### 2. 知识框架

```mermaid
graph TB
    subgraph "Chapter 11 framework"
    A["11.1 Linux stack<br/>+ swan 6 gotchas"] --> B["11.2 three scenarios"]
    B --> C["11.3 stack with MACsec"]
    B --> D["11.4 ops checklists"]
    C --> E["layered defense,<br/>per-layer troubleshooting"]
    D --> E
    end
```

图 11-2：第十一章知识框架

### 3. 延伸思考

1. 你的环境里"内网重叠"若已既成事实，选 NAT 豁免还是重编址？两条路各自把复杂度转移到哪里？
2. 远程接入的 split tunnel 配置错（该进隧道的直连了）如何被**自动**发现？（提示：11.4 的对账思路。）
3. 两层加密叠加时，"性能取短板"如何量化？给出一个用实验室两套工具测 MTU/吞吐的最小实验设计。

## 与后续章节的关联

- **后续章节深化**：[第十二章](../12_comparison/README.md)在四协议间做选型决策，与本章场景表互为输入
- **框架指导**：[9.5 节](../09_attacks/9.5_leaks_summary.md)的分层防御是 11.3 的理论底座；[10.5 节](../10_lab/10.5_troubleshooting.md)是 11.4 巡检命令的实验版
- **动手路径**：11.1 的差异清单每一条都能在实验室复跑里复现验证（make generate 后按 10.4 对账）

[第十二章](../12_comparison/README.md)将并置 IPsec、MACsec、TLS、WireGuard：一张横向总表、三组两两对比、一套选型决策法。

---

> 📝 **发现错误或有改进建议？** 欢迎提交 [Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) 或 [PR](https://github.com/johnfu-ai/IPsec_Lab/pulls)。
