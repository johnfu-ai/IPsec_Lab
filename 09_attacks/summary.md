## 本章小结

本章换了视角：把前八章的每个机制放到攻击者眼前重审，并以参考抓包为材料做了情报清点。

### 1. 核心要点回顾

**威胁模型**：三档对手（被动窃听/主动中间人/旁路）；store-now-decrypt-later 对抗靠 PFS 与密钥长度；隐藏通信存在性不在目标里。

**明文阶段暴露**：算法清单全暴露（高价值：水位评估 + 降级面探测）、密钥材料零暴露；身份/证书/选择器从第 3 帧起进密文（IKEv2 对 v1 的重要改进）；明文阶段可被掐断但不可被中间人（伪造响应过不了 AUTH）。

**重放与降级**：重放三条路都被窗口/ICV/MID 拦死，但全部静默（只进错误计数）；降级在 IKEv2 密码学上不成立（AUTH 覆盖全部协商报文），残余面是配置里的弱提案与"失败回退"逻辑；DoS 只有 cookie 减震，无解的部分交运维。

**PSK**：离线字典攻击（AUTH=prf(PSK,msg) 可离线验证）、身份层无 PFS、N² 分发困境、ID 查找键陷阱。PSK 的安全性上限是秘密的熵。

**泄露面**：帧长、时序、五元组、SPI/序号、会话存在性照旧可见；内层地址与载荷已隐藏；抗帧长分析没有廉价方案，防线靠分层叠加。

### 2. 知识框架

```mermaid
graph TB
    subgraph "Chapter 9 framework"
    A["threat model: 3 tiers"] --> B["SA_INIT leak audit"]
    B --> C["algorithm list = real gift"]
    A --> D["replay: silent drops"]
    A --> E["downgrade: crypto-blocked,<br/>config-vulnerable"]
    A --> F["PSK: offline dictionary"]
    A --> G["leaks: length/timing/5-tuple"]
    end

    C & D & E & F & G --> H["defense = layered + discipline"]
```

图 9-3：第九章知识框架

### 3. 延伸思考

1. 把本实验室的 SA_INIT 抓包交给一个"算法水位评估器"，它会给出什么结论？如果要骗过它（隐藏水位），协议得改什么？
2. 为什么"重放防御的静默性"本身被算作攻击面的一部分？（提示：告警缺失如何影响检测延迟。）
3. 若必须在两站点间用 PSK，你会怎么设计密钥的生成、分发与轮换流程，把 9.4 的四个坑都绕开？

## 与后续章节的关联

- **后续章节深化**：[第十章](../10_lab/README.md)提供亲手复现攻击面观察的实验路径
- **框架指导**：[11.3 节](../11_deployments/11.3_stack_with_macsec.md)与[11.4 节](../11_deployments/11.4_operations.md)把"分层防御"落成部署形态与巡检清单；[第十二章](../12_comparison/README.md)从攻击面对比四协议
- **动手路径**：[10.3 节](../10_lab/10.3_wireshark.md)的攻击者视角解码练习是 9.2 的实操版

[第十章](../10_lab/README.md)是全书动手部分：从"不跑 Docker 读 pcap"到完整复跑、Wireshark 解密、XFRM 对账与排障指南。

---

> 📝 **发现错误或有改进建议？** 欢迎提交 [Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) 或 [PR](https://github.com/johnfu-ai/IPsec_Lab/pulls)。
