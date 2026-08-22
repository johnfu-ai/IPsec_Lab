# 第五章 报文字节级解析

协议书读到这一章，该把放大镜架起来了。本章以 `captures/learning/full-session.pcap` 的 16 帧为唯一素材，从 IKE 头的比特布局一路解到 ESP 帧的 ICV，并以"密文分界线"和"十六帧全景"两个视角收束。所有引用的解码均出自 `captures/learning/` 的 tshark 产物——不装 Wireshark 也能逐行对照。

本章主要内容包括：

- **5.1 IKE 头与 SA 载荷比特布局**：28 字节头与提案结构的逐字段速查
- **5.2 IKE_SA_INIT 逐字节**：第 1-2 帧的完整解码导读（全书唯一能整读的 IKE 交换）
- **5.3 IKE_AUTH：密文分界线**：第 3-4 帧——外面看得见什么、里面藏了什么、端口为何漂移
- **5.4 CREATE_CHILD_SA：隧道模式第二条 CHILD_SA**：第 5-6 帧
- **5.5 ESP 帧逐字段**：第 7-16 帧的 SPI/序号/IV/密文/ICV 与 154 字节算术
- **5.6 十六帧全景：full-session.pcap 导读**：一张表读完一次会话

通过本章的学习，读者将能把 pcap 里任何一帧的每个字节归到正确的字段，并能仅凭帧长与 SPI 判断模式与方向。

```mermaid
graph TB
    A["full-session.pcap<br/>16 frames"] --> B["1-2: IKE_SA_INIT<br/>plaintext, UDP 500"]
    A --> C["3-4: IKE_AUTH<br/>ciphertext, UDP 4500"]
    A --> D["5-6: CREATE_CHILD_SA<br/>ciphertext, UDP 4500"]
    A --> E["7-16: ESP<br/>proto 50"]
    B --> F["readable: SA KE Nonce Notify"]
    C --> G["readable: header only"]
    E --> H["readable: SPI seq length"]
```
