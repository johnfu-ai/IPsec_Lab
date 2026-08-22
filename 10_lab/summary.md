## 本章小结

本章是操作手册：读（自带材料）、跑（一条命令复现）、挖（Wireshark/解密）、查（swanctl/xfrm）、修（按症状排障）。

### 1. 核心要点回顾

**零成本读**：仓库自带 16 帧 pcap + 全套 tshark 解码 + 双方日志，不跑 Docker 就能走完全书证据链；Wireshark 从 `\\wsl$\...` 直接打开。

**完整复跑**：`make generate` 八步流水线（起容器→等 VICI→抓包→两条 CHILD_SA→ping→导状态→解码）；swanctl 6 用 `--uri unix:///run/charon.vici` 而非 `--socket`；抓包必须先于 initiate。改提案/模式/身份是三个最有价值的动手实验。

**过滤器与解密**：`isakmp`（不是 `ikev2`）是本机 dissector 的名字；ESP 解密在 Preferences → ESP 里填 32 字节 key + 4 字节 salt（两条 SPI 各一条）；IKE 密文看日志比配解密表快。

**状态对账**：`--list-sas`（计数/时间/SPI）+ `ip xfrm state/policy`（密钥/选择器/位图）+ pcap 三方对账，数字不平即有故事。

**排障**：七个症状的最短路径——协商没起来、提案没交集、AUTH_FAILED（DN 严格匹配头号坑）、SA 建了流量明文（SPD 没命中）、单向通（rp_filter）、抓不到包（过滤/时序）、容器重启。万能重置 = down -v + pki + generate。

### 2. 知识框架

```mermaid
graph TB
    subgraph "Chapter 10 framework"
    A["10.1 read shipped artifacts"] --> B["10.2 rerun: make generate"]
    B --> C["10.3 filters + ESP decrypt"]
    C --> D["10.4 swanctl + xfrm audit"]
    D --> E["10.5 symptom-indexed fixes"]
    end

    E --> E1["top traps: DN match,<br/>policy miss, rp_filter, isakmp name"]
```

图 10-3：第十章知识框架

### 3. 延伸思考

1. 把 `make generate` 的产物与仓库自带版本 diff：哪些字段必然不同（SPI/密钥/时间戳），哪些必须相同（算法、身份、端口行为）？为什么？
2. 为什么实验室把解码放在宿主机 tshark 而不是容器里？（提示：镜像体积、工具版本、与读者本地环境的一致性。）
3. 设计一条"每 5 分钟自动对账 SA 计数与流量基线"的巡检脚本，会用到本章哪些命令？

## 与后续章节的关联

- **后续章节深化**：[第十一章](../11_deployments/README.md)把这套实验拓扑放大成真实部署；[第十二章](../12_comparison/README.md)决定"要不要用 IPsec"
- **框架指导**：[11.4 节](../11_deployments/11.4_operations.md)的运维清单是 10.5 的生产化版本
- **动手路径**：改提案/模式/身份三个实验（10.2.3）是通往第 7/2/6 章正文的反向入口

[第十一章](../11_deployments/README.md)将走出实验室：Linux 全栈部署、站点间与远程接入场景、与 MACsec 的叠加，以及生产环境的运维清单。

---

> 📝 **发现错误或有改进建议？** 欢迎提交 [Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) 或 [PR](https://github.com/johnfu-ai/IPsec_Lab/pulls)。
