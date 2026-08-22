## 本章小结

本章把 IKEv2 的报文结构走完：28 字节头部给出定位坐标，四种交换给出功能骨架，八类载荷给出内容词汇，SA 提案匹配给出协商规则。

### 1. 核心要点回顾

**头部**：Initiator/Responder SPI 标识 IKE SA（第 1 帧响应方 SPI 全零）；Exchange Type 区分四种交换；Flags 的 I（0x08）/R（0x20）标记方向与请求响应；Message ID 配对请求与响应；头部始终明文。

**四种交换**：SA_INIT（明文种密钥）、AUTH（密文里认证+首条 CHILD_SA）、CREATE_CHILD_SA（追加/rekey）、INFORMATIONAL（保活/删除/错误）。本会话用到前三种。

**载荷链**：Next Payload 串成链表；从第 3 帧起整条链被塞进类型 46 的密文容器，外只见 IV+密文+校验和，内情要看 charon 日志。TSi/TSr 是策略的线上形态，双方取交集。

**提案协商**：整体匹配不拆拼、按序取第一个可接受的、密钥长度是属性。一次会话两轮协商：IKE SA 用 CBC+HMAC，CHILD_SA 用 GCM，控制面与数据面算法可以也应该不同。

### 2. 知识框架

```mermaid
graph TB
    subgraph "Chapter 4 framework"
    A["IKE header: SPI pair, exch type,<br/>flags I/R, MID, length"] --> B["4 exchanges"]
    B --> B1["34 SA_INIT: plaintext"]
    B --> B2["35 AUTH: certs + first CHILD_SA"]
    B --> B3["36 CREATE_CHILD_SA: more / rekey"]
    B --> B4["37 INFORMATIONAL: ops"]
    B1 & B2 & B3 & B4 --> C["payload vocabulary:<br/>SA KE N ID CERT AUTH TS Notify"]
    C --> D["proposal matching:<br/>whole-set, ordered"]
    end
```

图 4-3：第四章知识框架

### 3. 延伸思考

1. 为什么 IKE 头必须始终明文，而载荷必须尽快密文化？如果 SPI 也加密，接收方会遇到什么死锁？
2. IKE_AUTH 把认证与首条 CHILD_SA 合并成一个往返——省了一个 RTT，代价是什么？（提示：失败时两种结果都归零。）
3. 双方 `proposals` 写得不一致时，为什么发起方在 SA_INIT 之后才收到 `NO_PROPOSAL_CHOSEN`，而不是第 1 帧就被拒？

## 与后续章节的关联

- **后续章节深化**：[第五章](../05_wire_format/README.md)把这四个概念落到 pcap 的逐字节解码
- **框架指导**：[4.3 节](4.3_payloads.md)的 CERT/AUTH 载荷在[第六章](../06_identity/README.md)展开；SA 变换在[第七章](../07_cipher_suites/README.md)按算法维度展开
- **动手路径**：`02-ike-sa-init-verbose.txt` 是本章最好的习题册——每个字段都在里面

[第五章](../05_wire_format/README.md)将进入字节级：IKE 头与 SA 载荷的比特布局、IKE_SA_INIT 逐字节、密文分界线、CREATE_CHILD_SA，以及 ESP 帧的每个字段，最后以 16 帧全景收束。

---

> 📝 **发现错误或有改进建议？** 欢迎提交 [Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) 或 [PR](https://github.com/johnfu-ai/IPsec_Lab/pulls)。
