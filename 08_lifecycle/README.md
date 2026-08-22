# 第八章 SA 生命周期

SA 不是谈好就一劳永逸的：它有生日、有寿命、要定期换钥匙、要确认对端还活着、死了要体面地下葬。本章讲 SA 从 INSTALLED 到删除的全过程——时间参数的读法、rekey 与 reauth 的区别、抗重放窗口的裁决逻辑，以及保活与判死。参考抓包里的会话只有 11 秒，但 swanctl 输出里的 `rekeying in 3289s` 透露了它本该走的完整一生。

本章主要内容包括：

- **8.1 时间参数：rekey_time 与 expires**：SA 的三段时间线与 swanctl 读法
- **8.2 换钥：rekey 与 reauth**：CHILD_SA rekey、IKE SA rekey、reauth 三条路径
- **8.3 ESP 序号与抗重放窗口**：位图窗口的裁决与 XFRM 里的账本
- **8.4 保活与判死：DPD 与 NAT-T keepalive**：怎么知道对端死了、死了之后怎么办

通过本章的学习，读者将能够读懂 `swanctl --list-sas` 的时间字段、解释 rekey 报文的位置、计算抗重放窗口的裁决，并配置 DPD。

```mermaid
graph LR
    A["INSTALLED<br/>t=0"] --> B["rekey_time<br/>e.g. 1h"]
    B --> C["rekey:<br/>new SA, overlap"]
    C --> D["expires / delete"]
    A --> E["no traffic? DPD probes"]
    E -->|"no reply"| F["mark dead, remove"]

    style C fill:#c8e6c9
```
