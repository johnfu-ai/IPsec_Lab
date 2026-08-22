## 本章小结

本章讲完 SA 的一生：时间参数、三条换钥路径、抗重放窗口、保活与判死。

### 1. 核心要点回顾

**时间参数**：`rekey_time`（到点换钥，缺省带 ±10% 抖动防雷鸣羊群）< `expires`（硬期限），另有字节/包数两个触发维度；换钥的硬理由是序号空间与密钥暴露累积，不是"旧了"。

**三条换钥路径**：CHILD_SA rekey（CREATE_CHILD_SA + N(REKEY_SA)，新旧重叠、reqid 不变）；IKE SA rekey（换 SPI 对与全部七把钥匙，含 SK_d）；reauth（全新 SA_INIT+AUTH，重新认证）。三者平滑度与代价递增。

**抗重放窗口**：位图 + 右缘 H，四种裁决（太老丢/重放丢/最新右移/窗口内置位）；XFRM 的 `seq/oseq/bitmap` 是窗口账本——参考会话 `seq 0x5, bitmap 0x1f` 与 pcap 序号 1-5 对账吻合。AEAD 下序号还是 nonce 纪律的一部分：不许回绕、不重复接受。

**保活与判死**：DPD 用空 INFORMATIONAL 探测（`dpd_delay=0` 是坑）；NAT-T keepalive 是给 NAT 看的 1 字节 0xFF；判死后按 `close_action`（none/clear/hold/restart）处置。

### 2. 知识框架

```mermaid
graph TB
    subgraph "Chapter 8 framework"
    A["installed"] --> B["rekey_time < expires"]
    B --> C{"which rekey?"}
    C --> C1["CHILD: CREATE_CHILD_SA+REKEY_SA"]
    C --> C2["IKE SA: new SPIs + 7 keys"]
    C --> C3["reauth: full redo"]
    A --> D["idle? DPD probes"]
    D -->|"no reply"| E["close_action"]
    A --> F["every packet: seq++"]
    F --> G["replay window verdicts"]
    end
```

图 8-4：第八章知识框架

### 3. 延伸思考

1. 一条 10Gbps 的站点间链路，`rekey_time=1h` 够吗？用 1500 字节均包算算序号消耗速率。
2. 高乱序跨国链路上窗口 32 误伤率 1%，调到 1024 后代价是什么？`bitmap` 的实现提示答案。
3. `close_action=restart` 遇上对端同样配置，会不会形成"重启风暴"？什么参数组合能避免？

## 与后续章节的关联

- **后续章节深化**：[第九章](../09_attacks/README.md)把窗口、保活、rekey 全部放到攻击者视角下重审
- **框架指导**：[9.3 节](../09_attacks/9.3_replay_downgrade.md)展开重放裁决的静默性与降级面；[11.4 节](../11_deployments/11.4_operations.md)把时间参数纳入运维清单
- **动手路径**：`swanctl --rekey` 与停容器实验（[8.4 节](8.4_liveness.md)）是亲手制造时间线的两个练习

[第九章](../09_attacks/README.md)将切换视角：把前八章的每个机制放到威胁模型下重审——明文协商暴露面、重放与降级、PSK 的固有问题，以及 ESP 到底不加密什么。

---

> 📝 **发现错误或有改进建议？** 欢迎提交 [Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) 或 [PR](https://github.com/johnfu-ai/IPsec_Lab/pulls)。
