# 附录 B：FAQ 十二问

按"读 pcap 时会问 → 跑实验时会问 → 想部署时会问"排序。每条给短答案与正文回链。

## Q1：IKE 不是加密数据的吗？为什么抓包能看到算法和一堆载荷？

IKE 是**控制面**——它谈密钥、不承载数据。第 1-2 帧（SA_INIT）必须明文：还没有共享密钥可加密。看到的算法清单、DH 公钥、随机数都不泄露密钥（安全性靠 ECDLP 数学）。详见 [1.2](../01_intro/1.2_position.md) 与 [5.2](../05_wire_format/5.2_sa_init_byte_by_byte.md)、[9.2](../09_attacks/9.2_sa_init_exposure.md)。

## Q2：为什么端口从 500 变成了 4500？

SA_INIT 里的 NAT 探测 Notify。双方都宣告了探测能力时，strongSwan 直接切换到 UDP 封装（4500），即使路径上没有 NAT。4500 上区分 IKE 与 ESP 靠前 4 字节：全零 = IKE（Non-ESP Marker），非零 = ESP 的 SPI。见 [5.3](../05_wire_format/5.3_ike_auth_boundary.md)。

## Q3：为什么 ping 走了隧道 SA，传输模式 SA 计数是 0？

SA 装上 ≠ 流量会走——**走路的是策略（SPD）**。两条 SA 选择器相同，后装的隧道策略优先级更高，截走了全部流量。`06-sa-xfrm-state.txt` 里传输模式 `0 bytes, 0 packets`、隧道 `5 packets` 就是证据。见 [2.4](../02_architecture/2.4_transport_tunnel.md)。

## Q4：ESP 帧里为什么有两个 SPI？哪个是"我的"？

每个方向一条 SA、一个 SPI。出站 SPI 是**对端**分配的（对端拿它做入站查表），入站 SPI 是本机分配的。swanctl 的 `in`/`out` 前缀按本机视角标注。见 [2.2](../02_architecture/2.2_sa_and_spi.md)。

## Q5：`ip xfrm state` 里那串 hex 是什么？能公开吗？

AEAD 密钥材料：36 字节 = 32 字节 AES key + 4 字节 GCM salt——**这就是本次会话的 ESP 密钥**，泄露即整条 pcap 透明。仓库里的这串是演示材料（克隆即视为已泄露）。见 [3.3](../03_key_hierarchy/3.3_child_keymat.md) 与 [10.3](../10_lab/10.3_wireshark.md)。

## Q6：IKE_AUTH 报文里到底藏了什么？怎么看？

密文容器（载荷类型 46）装着 IDi/IDr、CERT、AUTH、SA、TSi/TSr 及一排 Notify。两条路：配置 IKE 解密表（要会话密钥），或读 charon 日志的载荷清单行 `generating IKE_AUTH request 1 [ IDi CERT … ]`——后者零成本，本书走这条路。见 [5.3](../05_wire_format/5.3_ike_auth_boundary.md)。

## Q7：AUTHENTICATION_FAILED 但证书明明是对的？

证书有效 ≠ 身份匹配——两道独立的门。strongSwan 6 对 subject DN 严格匹配：`id = "CN=xxx"`（一行 DN）配不上证书的 `C=US, O=…, CN=xxx`（三行 subject）。写完整 DN 或改用 SAN 匹配。本书参考日志里保留着两次失败现场。见 [6.4](../06_identity/6.4_dn_matching.md)。

## Q8：`esp_proposals` 里带不带 DH 组有什么区别？

带了（如 `aes256gcm128-ecp256`）= 这条 CHILD_SA 自己做一次 DH = **PFS**：SK_d 泄露不影响它的历史流量。不带 = 密钥挂靠 IKE SA 那次 DH。swanctl 里显示为 `/ECP_256` 尾巴。见 [3.4](../03_key_hierarchy/3.4_pfs.md)。

## Q9：ESP 为什么用 GCM 而 IKE 用 CBC+HMAC？

控制面求稳（报文少、兼容性优先），数据面求快（每包都加密认证，AEAD 一次调用+硬件加速几乎免费）。两边算法可以也应该不同。见 [7.1](../07_cipher_suites/7.1_ike_suite.md)/[7.2](../07_cipher_suites/7.2_esp_aead.md)。

## Q10：抗重放窗口 32 是不是太小了？

低乱序链路够用；高乱序（跨国 WAN、ECMP、多路径）建议 64-1024。窗口太小会误伤合法延迟包——症状是 SA 计数掉包但抓包双端都发了。**绝不能设 0（关闭）**。见 [8.3](../08_lifecycle/8.3_replay_window.md)。

## Q11：PSK 和证书到底怎么选？

PSK 的安全性上限是那个秘密的熵：口令型 PSK 可被离线字典攻击（捕获一次 AUTH 即可离线遍历），且 N 个站点要 N² 个秘密。≥128 位随机密钥由密管系统分发的点对点场景可接受；多站点企业网上证书。见 [9.4](../09_attacks/9.4_psk_traps.md)。

## Q12：有了 TLS / 想用 WireGuard，还需要 IPsec 吗？

TLS 盖不住无 TLS 栈的流量（ICMP、内部协议、管理面），也不提供网络层全覆盖——两者是分工不是替代（[12.3](../12_comparison/12.3_vs_tls_wireguard.md)）。WireGuard 与 IPsec 同层竞争：两端自主可控、求简单 → WG；异构对端、证书体系、精细策略、合规映射 → IPsec。选型决策树见 [12.4](../12_comparison/12.4_choosing.md)。

---

> 📝 **发现错误或有改进建议？** 欢迎提交 [Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) 或 [PR](https://github.com/johnfu-ai/IPsec_Lab/pulls)。
