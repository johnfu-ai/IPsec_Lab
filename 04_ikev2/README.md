# 第四章 IKEv2 协议详解

前三章绕着 IKE 走：它的产物（SA）、它的密钥（SK_*）、它的模式。本章正面拆开 IKEv2 本体——先认头部，再数交换，然后过一遍载荷货架，最后讲清提案是怎么选出来的。读完本章，pcap 里 6 帧 IKE 的每一行解码都不再有生词。

本章主要内容包括：

- **4.1 IKE 头部：SPI、交换类型与标志**：28 字节固定头，所有 IKE 报文的公共信封
- **4.2 四种交换：一次会话用到的三种**：IKE_SA_INIT / IKE_AUTH / CREATE_CHILD_SA / INFORMATIONAL
- **4.3 载荷一览：SA / KE / Nonce / ID / CERT / AUTH / TS / Notify**：一整排载荷的用途速查
- **4.4 提案协商：SA 载荷怎么选**：发起方列表 × 响应方策略的匹配规则

通过本章的学习，读者将能够仅凭 IKE 头区分任意报文属于哪种交换、哪个方向、请求还是响应，并能读懂 charon 日志里 `[ IDi CERT N(INIT_CONTACT) CERTREQ IDr AUTH SA TSi TSr ]` 这样的载荷列表。

```mermaid
graph TB
    A["IKE header<br/>28 bytes"] --> B["Exchange type"]
    B --> C1["34: IKE_SA_INIT<br/>plaintext"]
    B --> C2["35: IKE_AUTH<br/>encrypted"]
    B --> C3["36: CREATE_CHILD_SA"]
    B --> C4["37: INFORMATIONAL"]
    C1 & C2 & C3 & C4 --> D["Payload chain:<br/>SA KE N ID CERT AUTH TS Notify"]
```
