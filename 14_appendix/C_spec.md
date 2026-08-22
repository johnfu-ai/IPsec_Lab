# 附录 C：实验室规格

复现本书实验所需的环境对表。

## 软件版本（参考会话实际使用）

| 组件 | 版本 | 角色 |
|---|---|---|
| Ubuntu | 26.04 LTS（容器基础镜像） | 实验环境 |
| strongSwan | **6.0.4**（`charon-systemd` / `swanctl` / `pki`） | IKE 守护进程与工具 |
| tshark | 4.x（宿主机） | pcap 解码 |
| tcpdump | 容器内 | 抓包 |
| Linux 内核 | 6.6+（宿主 WSL2） | XFRM 数据面 |
| Node.js | 18+（构建书用） | Honkit |

## 拓扑

```
Docker bridge: ipsec-net (10.10.0.0/24, gw 10.10.0.1)
├── ipsec-client  10.10.0.10   IKE 发起方（抓包点：eth0）
└── ipsec-server  10.10.0.20   IKE 响应方
```

- 容器：`privileged: true` + `cap_add: [NET_ADMIN, SYS_MODULE]`（装 XFRM 状态需要）
- 卷挂载：`config/`、`pki/`、`logs/`、`captures/`、`/lib/modules`（只读）
- sysctl：`ip_forward=1`、`rp_filter=0`

## 密码参数

| 项 | 值 |
|---|---|
| IKE 提案 | `aes256-sha384-ecp256`（AES-256-CBC / HMAC-SHA2-384 / PRF-SHA2-384 / ECP-256） |
| ESP 提案 | `aes256gcm128-ecp256`（AES-256-GCM-16 + PFS） |
| 认证 | ECDSA-256 证书，实验室自签 CA |
| 证书身份 | 完整 DN（`C=US, O=IPsec Lab, CN=…`） |
| CHILD_SA | `esp-transport`（transport）+ `esp-tunnel`（tunnel），选择器 `10.10.0.10/32 ↔ 10.10.0.20/32` |

## 参考会话（captures/learning/）

- 16 帧：IKE_SA_INIT ×2 → IKE_AUTH ×2 → CREATE_CHILD_SA ×2 → ESP ×10（5 次 ping 往返）
- IKE SPI：`0b5e3816cace5b31_i / aff64ab3dfb2c767_r`
- ESP SPI：隧道 `c3648e95`（10→20）/ `c33c7c08`（20→10）；传输 `cd2c65fa` / `ce2ea3f8`（计数 0）
- 生成脚本：`scripts/generate-learning-artifacts.sh`（`make generate`）

## 边界与不做的事

- 仅教育用途；演示密钥与证书不用于任何真实网络
- 不含高可用、动态路由、EAP、MOBIKE 等扩展（正文标注了对应章节）
- WSL2 环境下未测 `modprobe esp` 之外的卸载特性；数据面为内核 XFRM 标准路径
- `ipsec-capture` 独立抓包容器不在当前 compose 中——抓包在 client eth0 完成（IKE 端点能看到双向）

## 丛书规格对照

| 仓库 | 层 | 数据面实现 |
|---|---|---|
| IPsec_Lab（本书） | L3 | Linux XFRM 真 ESP |
| MACsec_Lab | L2 | 构造帧（WSL2 无 CONFIG_MACSEC）+ 密码学可验 |
| IEEE_802.1X_Lab | L2 接入 | EAPOL 实验环境 |
| PKI_TLS_Lab | L4/PKI | mTLS/CMP |

---

> 📝 **发现错误或有改进建议？** 欢迎提交 [Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) 或 [PR](https://github.com/johnfu-ai/IPsec_Lab/pulls)。
