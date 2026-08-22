# 第一章 初识 IPsec

IP 是整个互联网的承载层，但原生 IP 报文是明文的：路径上的任何一台路由器、任何一段被搭线的链路、任何一个伪造的源地址，都可以读取、篡改、重放流量。IPsec（IP Security）在网络层为 IP 补上了这一课——密钥自动协商由 IKEv2 完成，逐包保护由 ESP 完成。本章是全书的入口，帮助读者在进入字节与密钥细节之前，先建立对 IPsec 的整体认知。

本章主要内容包括：

- **1.1 明文 IP 网络的风险：为什么需要 IPsec**：从嗅探、篡改、重放与路由欺骗四重威胁出发，理解网络层加密的动机
- **1.2 IPsec 在网络栈中的位置**：网络层定位、两个协议号/端口号、一条会话在抓包里的样子
- **1.3 能做什么，不能做什么**：安全服务清单与能力边界，避免对网络层加密的常见误解
- **1.4 本书与实验室：可验证的知识库**：16 帧参考抓包、字段级解码与 charon 日志如何构成"证据链"

通过本章的学习，读者将能够说清楚 IPsec 解决什么问题、在协议栈的哪一层工作、能提供与不能提供哪些安全服务，并知道如何用配套实验室验证书中的每一个论断。

```mermaid
graph TB
    A["Plaintext IP risks"] --> B["Network-layer protection<br/>IKEv2 + ESP"]
    B --> C["What it provides<br/>confidentiality / integrity / anti-replay"]
    B --> D["What it does not<br/>link-layer cover / traffic analysis"]
    C --> E["The verifiable lab<br/>16-frame pcap + XFRM state"]
    D --> E
```
