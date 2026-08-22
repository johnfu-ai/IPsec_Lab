# 附录 A：术语表（中英对照）

按主题分组。中文为本书用法，英文为 RFC 7296 / 4303 / strongSwan 原文拼写——查日志与抓包时以英文为准。

## 协议与体系

| 英文 | 中文 | 一句话定义 |
|---|---|---|
| IPsec | IP 安全体系 | 网络层保护体系 = IKE（控制面）+ ESP/AH（数据面） |
| IKE (Internet Key Exchange) | 因特网密钥交换 | 协商 SA 的控制面协议，本书指 IKEv2（RFC 7296） |
| ESP (Encapsulating Security Payload) | 封装安全载荷 | 提供加密+认证的数据面协议（IP proto 50，RFC 4303） |
| AH (Authentication Header) | 认证头 | 仅认证的数据面协议，已被边缘化（13.1） |
| SA (Security Association) | 安全关联 | 算法+密钥+参数+生存期的集合，单向（2.2） |
| IKE SA / CHILD_SA | IKE 安全关联 / 子安全关联 | 控制面 SA / 数据面（ESP）SA，一对多（2.1） |
| SPI (Security Parameters Index) | 安全参数索引 | 32 位 SA 标识，接收方分配、明文传输（2.2） |
| SADB / SPD | 安全关联库 / 安全策略库 | 两张内核表：怎么保护 / 保护什么（2.3） |
| XFRM | （内核变换框架） | Linux 的 SA/SP 与 transform 实现（2.3） |
| Transport / Tunnel mode | 传输 / 隧道模式 | 保留原 IP 头 / 加密整个原包（2.4） |
| NAT-T (NAT Traversal) | NAT 穿越 | UDP 4500 封装 + Non-ESP Marker（5.3） |

## 交换与报文

| 英文 | 中文 | 一句话定义 |
|---|---|---|
| IKE_SA_INIT | 初始交换 | 明文的第一次交换，类型 34（4.2/5.2） |
| IKE_AUTH | 认证交换 | 密文里的认证+首条 CHILD_SA，类型 35（4.2/5.3） |
| CREATE_CHILD_SA | 子 SA 交换 | 追加/rekey CHILD_SA 或 IKE SA，类型 36（4.2/5.4） |
| INFORMATIONAL | 信息交换 | 保活/删除/错误通告，类型 37（4.2/8.4） |
| Exchange Type | 交换类型 | IKE 头第 18 字节（4.1） |
| Message ID (MID) | 报文标识 | 请求/响应配对与重传计数（4.1） |
| Flags | 标志 | I(0x08) 发起方 / R(0x20) 响应（4.1） |
| Next Payload | 下一载荷 | 载荷链表的指针（5.1） |
| Non-ESP Marker | 非 ESP 标记 | 4500 端口上 4 字节全零 = 这是 IKE（5.3） |

## 载荷

| 英文 | 中文 | 一句话定义 |
|---|---|---|
| SA payload | 安全关联载荷 | 提案-变换-属性三层（4.4/5.1） |
| Proposal / Transform | 提案 / 变换 | 算法组合 / 单个算法项（4.4） |
| KE (Key Exchange) | 密钥交换载荷 | DH 公钥（3.1） |
| Ni / Nr (Nonce) | 发起方/响应方随机数 | SKEYSEED 的新鲜度原料（3.1） |
| IDi / IDr | 发起方/响应方身份 | 身份声明，密文内（4.3） |
| CERT / CERTREQ | 证书 / 证书请求载荷 | 证书本体 / 点名 CA（6.2） |
| AUTH | 认证载荷 | 签名或 MAC 的身份证明（6.3） |
| TSi / TSr | 流量选择器 | 保护哪些流量的声明（4.3） |
| Notify (N) | 通知载荷 | 杂项：能力宣告与错误码（4.3） |
| SK payload (46) | 加密认证载荷 | IV+密文+校验和的容器（4.3/5.3） |

## 密钥体系

| 英文 | 中文 | 一句话定义 |
|---|---|---|
| SKEYSEED | 密钥种子 | `prf(Ni|Nr, g^ir)`，一切 IKE 密钥之源（3.1） |
| SK_d | 派生钥匙 | 唯一跨层，派生 CHILD_SA KEYMAT（3.2） |
| SK_ei / SK_er | 加密钥匙 | IKE 载荷加密，按方向分离（3.2） |
| SK_ai / SK_ar | 完整性钥匙 | IKE 报文 MAC，按方向分离（3.2） |
| SK_pi / SK_pr | 认证明文钥匙 | 只进 AUTH 的签名材料（3.2/6.3） |
| KEYMAT | 密钥材料 | `prf+(SK_d, ...)` 的输出，切分为 ESP key+salt（3.3） |
| prf / prf+ | 伪随机函数 / 其迭代版 | 密钥派生的搅拌机（3.1/3.3） |
| DH / ECDLP | Diffie-Hellman / 椭圆曲线离散对数问题 | 明文交换的数学安全根基（3.1） |
| PFS (Perfect Forward Secrecy) | 完美前向保密 | 密钥泄露不回解历史（3.4） |
| AEAD | 认证加密关联数据 | 一次调用同时给保密与认证（7.2） |
| GCM / GHASH | 伽罗瓦计数器模式 | AES-GCM 的认证部件（7.2） |
| AAD | 附加认证数据 | 只认证不加密的部分（SPI/序号）（7.2） |
| Salt | 盐 | GCM nonce 的固定 4 字节前缀（3.3/7.2） |

## 证书与身份

| 英文 | 中文 | 一句话定义 |
|---|---|---|
| PKI | 公钥基础设施 | CA 签发证书的体系（6.1） |
| DN (Distinguished Name) | 可分辨名称 | `C=US, O=…, CN=…` 的有序序列（6.4） |
| SAN | 主体备用名称 | 证书里的 IP/FQDN 别名（6.1） |
| serverAuth / clientAuth | 服务端/客户端标志 | 证书用途 EKU（6.1） |
| ECDSA | 椭圆曲线数字签名算法 | 本书认证方法（6.1/6.3） |

## 生命周期与运维

| 英文 | 中文 | 一句话定义 |
|---|---|---|
| rekey | 换钥 | 到点换新 SA（8.2） |
| reauth | 重新认证 | 推倒重来（含新证书验证）（8.2） |
| rekey_time / life_time | 换钥时间 / 寿命 | 软期限 / 硬期限（8.1） |
| anti-replay window | 抗重放窗口 | 位图 + 右缘的裁决机制（8.3） |
| DPD (Dead Peer Detection) | 对端死亡探测 | 空 INFORMATIONAL 保活（8.4） |
| close_action | 关闭动作 | 判死后的处置（8.4） |
| MOBIKE | 移动 IKE | 端点漂移不断链（13.2） |
| reqid | 请求标识 | strongSwan/XFRM 里关联 SA 与策略的本地编号（2.2） |
| VICI | （strongSwan 控制接口） | swanctl 与 charon 的通信通道（10.4） |
| trap / start_action | 触发策略 | 按需建 SA 的策略形态（2.3） |

---

> 📝 **发现错误或有改进建议？** 欢迎提交 [Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) 或 [PR](https://github.com/johnfu-ai/IPsec_Lab/pulls)。
