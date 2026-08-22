# 第十三章 标准演进

协议不是从石头里蹦出来的。IKEv2 的每个设计决定背后都有 IKEv1 的伤疤，ESP 的 GCM 化背后是十年算法更替。本章三节：IKEv1 到 v2 的演进教训、算法与扩展的现代化路线图、以及实现生态（strongSwan / libreswan / Linux XFRM）的格局。

本章主要内容包括：

- **13.1 从 IKEv1 到 IKEv2**：v1 的八种模式为什么死、v2 砍掉了什么换来了什么
- **13.2 算法与扩展的现代化**：RFC 7296 之后的配套演进（AEAD、ECP、分片、MOBIKE、后量子）
- **13.3 实现生态：strongSwan / libreswan / 内核 XFRM**：主流实现格局与本书实验栈的位置

通过本章的学习，读者将能把前十二章的每个机制挂到它的标准出处，并判断"读哪份 RFC"。

```mermaid
graph LR
    A["1998<br/>IKEv1 RFC 2409"] --> B["2005<br/>IKEv2 RFC 4306"]
    B --> C["2014<br/>IKEv2 RFC 7296"]
    C --> D["extensions:<br/>MOBIKE / fragment / PPK / PQC"]
    E["1995 ESP RFC 1829"] --> F["2005<br/>RFC 4303"]
    F --> G["AEAD era:<br/>RFC 4106 / 8221"]

    style C fill:#c8e6c9
    style G fill:#c8e6c9
```
