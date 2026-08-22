<div align="center">

<h1>IPsec 学习指南</h1>

<p>
<a href="https://github.com/johnfu-ai/IPsec_Lab/blob/master/LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT"></a>
<a href="https://github.com/johnfu-ai/IPsec_Lab"><img src="https://img.shields.io/github/stars/johnfu-ai/IPsec_Lab?style=social" alt="GitHub stars"></a>
<a href="https://img.shields.io/badge/IKE-IKEv2%20ECDSA-blue" alt="IKE"><img src="https://img.shields.io/badge/IKE-IKEv2%20ECDSA-blue" alt="IKE"></a>
<a href="https://img.shields.io/badge/ESP-AES--256--GCM-blue" alt="ESP"><img src="https://img.shields.io/badge/ESP-AES--256--GCM-blue" alt="ESP"></a>
<a href="captures/learning/"><img src="https://img.shields.io/badge/captures-16%20frames-orange" alt="Captures"></a>
</p>

<p><em>IKEv2 / ESP 知识库与可验证实验室：从 SKEYSEED 到字节级报文，从证书认证到攻击面与选型</em></p>

</div>

---

## 关于本书

IP 承载着几乎所有现代流量，但原生 IP 报文是明文的：路径上的任何一台路由器、任何一段被搭线的链路，都可以读取、篡改、重放载荷。IPsec 在网络层为 IP 补上了这一课——用 IKEv2 在 UDP 500/4500 上自动协商密钥，用 ESP（IP 协议号 50）逐包加密与认证，对应用完全透明。

《IPsec 学习指南》是关于 IKEv2 与 ESP 的体系化知识库，同时是一个**可验证的实验室**：一次真实 strongSwan 会话的 16 帧参考抓包（`captures/learning/full-session.pcap`，Wireshark 可直接打开）、不依赖 Wireshark 解密表的字段级 tshark 解码、ECDSA-256 证书互认的完整密文内证据（charon 载荷级日志），外加覆盖协议、密钥、证书、攻防、部署与选型的十三章正文。书里的每一个关键论断，都能在某个 pcap 帧、某份解码文件或某条日志里找到证据。

无论你是希望看懂 IPsec 抓包的网络工程师、评估网络层加密方案的安全工程师，还是准备落地站点间 VPN 的架构师，都能从本书中获得完整的知识路径。

---

## 目标读者

- **网络工程师**：需要看懂 IKE/ESP 报文、诊断 VPN 协商与丢包故障
- **安全工程师**：需要理解网络层加密的攻击面、能力边界与缓解手段
- **协议与内核开发者**：需要字节级格式、密钥派生细节与 XFRM 状态模型
- **架构师与技术管理者**：需要在 IPsec / MACsec / TLS / WireGuard 之间做选型决策
- **网络专业学生与研究者**：希望系统学习 IKEv2 / ESP 而非碎片化教程

---

## 你将学到什么

阅读本书后，你将能够：

1. **掌握 IPsec 的密钥体系**
   - 分清 IKE SA 与 CHILD_SA、SKEYSEED 与七把 SK_* 钥匙各自的角色
   - 看懂 DH 公钥与 Nonce 如何在明文交换里种出加密通道
   - 理解 ESP 密钥如何经 `prf+(SK_d, Ni|Nr)` 派生、PFS 为何要再做一次 DH

2. **读懂每一条报文**
   - IKE 头的 SPI / 交换类型 / Flags / Message ID 逐字段布局
   - IKE_SA_INIT 的 SA / KE / Nonce / Notify 载荷逐字节
   - IKE_AUTH 的密文分界：外面看得见什么、里面藏了什么
   - ESP 的 SPI / 序号 / IV / 密文 / ICV，以及传输模式与隧道模式的帧长差

3. **理解证书认证的每个环节**
   - CERTREQ / CERT / AUTH 载荷如何完成 ECDSA 双向认证
   - 身份匹配为什么必须用完整 DN（一次真实的 AUTHENTICATION_FAILED 排障）
   - 实验室 PKI 的三张证书与 SAN / keyUsage 标志

4. **建立攻防与选型的判断力**
   - 明文协商阶段暴露了什么、重放与降级的原理
   - IPsec 与 MACsec / TLS / WireGuard 的逐维度对比与叠加使用
   - Linux strongSwan + XFRM 的真实部署路径

---

## 本书特色

- **知识库 + 实验室一体**：每个主题都有成体系的正文，也有可打开、可复现的 pcap
- **真内核数据面**：ESP 由 Linux XFRM 实际加密发出，不是合成帧；`ip xfrm state` 可对照抓包
- **字段级解析**：不依赖 Wireshark 解密表也能跟完控制面——每个交换都有 tshark 逐字段解码
- **中英对照**：60+ 术语双语术语表，方便对照 RFC 原文阅读

---

## 阅读建议

本书采用循序渐进的结构，建议按顺序阅读：

- **第一部分（第 1-3 章）** 建立基础认知：IPsec 是什么、体系结构、密钥体系
- **第二部分（第 4-8 章）** 深入协议细节：IKEv2、字节级报文、证书、套件与生命周期
- **第三部分（第 9-12 章）** 攻防与实战：攻击面、动手实验、部署与协议对比
- **第四部分（第 13 章与附录）** 标准演进、术语表、FAQ 与抓包导读

对于时间有限的读者，可优先阅读第 1 章、第 3 章、第 5 章和第 10 章，快速建立整体认知。

---

## 五分钟快速上手

体验"可验证实验室"，只需这 3 个步骤：

1. **开抓包（2 分钟）**：用 Wireshark 打开 `captures/learning/full-session.pcap`，过滤 `isakmp || esp`——16 帧就是一次完整的 IPsec 会话
2. **对照读（2 分钟）**：打开 [第 5.6 节](05_wire_format/5.6_session_panorama.md)的十六帧全景表，逐帧对照 pcap
3. **钻字节（1 分钟）**：读 `captures/learning/02-ike-sa-init-verbose.txt`，这是全书唯一能完整解码的 IKE 交换

完成这 3 步，你就摸到了这本书的"证据链"：正文里的每个论断都指向某帧报文或某条解码行。

---

## 学习路线图

```mermaid
graph LR
    A["<b>Foundation</b><br/>Ch.1-3<br/>arch & keys"] -->|read the wire| B["<b>Network Engineer</b><br/>Ch.1-5, 10<br/>captures & Wireshark"]
    A -->|threat model| C["<b>Security Engineer</b><br/>Ch.1-3, 9<br/>attack surface"]
    A -->|byte level| D["<b>Protocol Developer</b><br/>Ch.4-8, 13<br/>IKEv2 & suites"]
    B -->|deploy| E["<b>Architect</b><br/>Ch.11-12<br/>deploy & compare"]
    C -->|choose| E
    D -->|standards| E

    style A fill:#c8e6c9
    style B fill:#a5d6a7
    style C fill:#81c784
    style D fill:#66bb6a
    style E fill:#4caf50
```

### 学习角色对比

| 角色 | 推荐章节 | 学习重点 | 预期成果 |
|------|---------|---------|---------|
| **网络工程师** | 第 1-5、10 章 | 抓包导读、字段解析、Wireshark、排障 | 能独立诊断 VPN 协商与丢包问题 |
| **安全工程师** | 第 1-3、6、9 章 | 明文协商暴露面、重放/降级、证书校验 | 能评估网络层加密方案的能力边界 |
| **协议开发者** | 第 4-8、13 章 | IKEv2 状态机、密钥派生、RFC 对照 | 能按标准实现或审计协议栈 |
| **架构师** | 第 1、11-12 章 | 部署路径、四协议选型与叠加 | 能制定网络层加密方案 |

---

## 作者说明

本书的参考抓包由一次真实的 Docker 化 strongSwan 会话产生（strongSwan 6.0.4 / charon-systemd，Ubuntu 26.04 容器）：两个 privileged 容器挂在 Docker bridge `ipsec-net` 上，数据面是 Linux **XFRM** 打出来的真 ESP，控制面是 charon 的真 IKEv2。写作环境为 WSL2。`captures/learning/06-sa-xfrm-state.txt` 里的会话密钥属于这次演示 SA，一克隆就当已经泄露。

---

## 推荐阅读

本书是链路安全丛书的一部分。以下仓库与本书形成互补：

| 书名 | 与本书的关系 |
|------|------------|
| [MACsec_Lab](https://github.com/johnfu-ai/MACsec_Lab) | 链路层加密的姊妹指南，与第 12 章对比互为参照 |
| [IEEE_802.1X_Lab](https://github.com/johnfu-ai/IEEE_802.1X_Lab) | EAPOL/EAP-TLS 受控端口实验，证书体系的前篇 |
| [PKI_TLS_Lab](https://github.com/johnfu-ai/PKI_TLS_Lab) | CMP / mTLS 实验，第六章证书主题的延伸 |

---

## 快速开始

### 在线阅读

👉 **推荐**：[在线阅读（GitHub Pages）](https://johnfu-ai.github.io/IPsec_Lab/)

### 本地阅读（Honkit）

```bash
npm install        # 安装 Honkit（一次性）
make serve         # http://localhost:4000 热重载预览
```

### 离线构建

```bash
make book          # 生成 _book/ 静态站点，可离线浏览或自行托管
```

### 运行实验室

```bash
make doctor      # 检查 docker / tshark
make generate    # 拉起容器，重抓 16 帧 + 重新解码 captures/learning/
sudo make lab    # 可选：PKI + 构建 + 抓包 + 分析一条龙
```

仓库里已有一份参考抓包，**不跑 Docker 也能读**：打开 `captures/learning/full-session.pcap`，对照[第 5.6 节](05_wire_format/5.6_session_panorama.md)即可。

---

## 参与贡献

欢迎贡献！您可以通过以下方式参与：

- 🐛 [提交 Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) — 报告错误或提出建议
- 📝 [提交 PR](https://github.com/johnfu-ai/IPsec_Lab/pulls) — 改进内容或修复 typo
- ⭐ Star 本项目 — 帮助更多人发现这本书

---

## 免责声明

本书只用于理解 IKEv2 / ESP 的报文格式、证书认证和传输/隧道封装。

- 不要把仓库里的密钥、镜像或脚本部署到生产或你没有明确授权的网络。
- 参考 pcap 与 `06-sa-xfrm-state.txt` 里的 AES-GCM 会话密钥是**演示材料**，一克隆就视为已泄露。
- 作者不对误用承担责任。
- 本书的格式，参考了 [ai_security_guide](https://github.com/yeasy/ai_security_guide)

---

## 许可证

本书采用 [MIT](LICENSE) 许可证。RFC 标准文本本身不在本仓库；实现与解读按公开条款（RFC 7296 / 4303 / 8221 等）编写。
