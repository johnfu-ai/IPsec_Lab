## 本章小结

本章回看标准史与生态：IKEv1 的教训如何塑造 IKEv2、扩展 RFC 如何滚动现代化、实现格局如何分工。

### 1. 核心要点回顾

**IKEv1→v2**：v1 的八模式组合（aggressive 明文身份 + PSK 离线字典 + 协商未被完整签名）死于一堆伤疤；v2 砍成四种交换、身份永进密文、AUTH 覆盖全部报文、首条 CHILD_SA 搭车——6 帧 8 毫秒建两条 SA（本实验室实测）。AH 因与 NAT 不兼容被边缘化。

**现代化**：算法侧 AEAD（RFC 4106/5282）与 ECP 组普及、RFC 8221 给出推荐基线、后量子（RFC 9370）在上路；扩展侧 NAT-T/MOBIKE/分片/重定向/多认证各自成 RFC——**第 1 帧的五个 Notify 就是五份扩展的入口**。跟踪姿势：IANA 三张注册表 + ipsecme。

**生态**：strongSwan（charon、插件化、swanctl/VICI）与 libreswan（pluto、传统派）两个用户态家族**共用内核 XFRM 数据面**；WireGuard 自成一体不走 XFRM；跨平台方言差异在配置语法与默认值，协议层互通。

### 2. 知识框架

```mermaid
graph TB
    subgraph "Chapter 13 framework"
    A["IKEv1 scars"] --> B["IKEv2 design"]
    B --> C["extensions roll forward:<br/>5 notifies = 5 RFCs"]
    C --> D["algorithm baseline: RFC 8221"]
    D --> E["ecosystem: 2 daemons, 1 kernel plane"]
    E --> F["lab stack: strongSwan 6 + XFRM<br/>= both windows open"]
    end
```

图 13-2：第十三章知识框架

### 3. 延伸思考

1. 如果 v1 的 aggressive 模式当年不存在，PSK 离线字典攻击面会不会小得多？协议设计里"为易用性开的后门"还有哪些现代等价物？
2. XFRM 作为公共数据面被两个守护进程共用——这种"内核统一 + 用户态竞争"的架构有什么长期优劣？（对照 WireGuard 的一体化。）
3. 挑一个本书未实现的扩展（如 PPK、MOBIKE），设计一个在实验室复现它的最小实验。

## 与后续章节的关联

- **回望全书**：本章的"标准-本书"对照表（13.2.4）是全书引用的索引页
- **动手路径**：[附录 D](../14_appendix/D_reports.md) 的抓包导读是"用 pcap 重走全书"的最后一程
- **丛书下一步**：[MACsec_Lab](https://github.com/johnfu-ai/MACsec_Lab) 的标准演进章（802.1AE/802.1X 侧）与本章互为镜像

---

> 📝 **发现错误或有改进建议？** 欢迎提交 [Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) 或 [PR](https://github.com/johnfu-ai/IPsec_Lab/pulls)。
