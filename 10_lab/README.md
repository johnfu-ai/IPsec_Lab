# 第十章 动手实验室

理论到此为止。本章是实验室的完整操作手册：零依赖地读参考抓包、一条命令完整复跑、用 Wireshark/tshark 深挖（包括 ESP 解密）、在容器里查 XFRM 状态，最后是按症状组织的排障指南。

本章主要内容包括：

- **10.1 快速开始：不跑 Docker 也能读**：仓库自带材料的零成本打开方式
- **10.2 完整复跑：generate-learning-artifacts.sh**：从拉容器到重新生成全部学习产物
- **10.3 Wireshark 与 tshark：过滤器与 ESP 解密**：显示过滤器速查与把第 7-16 帧解开的步骤
- **10.4 容器里看状态：swanctl 与 ip xfrm**：SA/策略/计数的对账操作
- **10.5 排障指南**：按症状索引的故障树

通过本章的学习，读者将能独立完成"读—跑—挖—查—修"的完整闭环。

```mermaid
graph LR
    A["10.1 read<br/>no Docker"] --> B["10.2 rerun<br/>make generate"]
    B --> C["10.3 dig<br/>Wireshark/decode"]
    C --> D["10.4 audit<br/>xfrm/swanctl"]
    D --> E["10.5 fix<br/>troubleshooting"]
```
