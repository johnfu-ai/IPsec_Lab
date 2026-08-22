# 目录

* [IPsec 学习指南](README.md)

## 第一部分：基础篇

* [第一章 初识 IPsec](01_intro/README.md)
  * [1.1 明文 IP 网络的风险：为什么需要 IPsec](01_intro/1.1_why_ipsec.md)
  * [1.2 IPsec 在网络栈中的位置](01_intro/1.2_position.md)
  * [1.3 能做什么，不能做什么](01_intro/1.3_scope.md)
  * [1.4 本书与实验室：可验证的知识库](01_intro/1.4_the_lab.md)
  * [本章小结](01_intro/summary.md)

* [第二章 体系结构：两大协议与两张内核表](02_architecture/README.md)
  * [2.1 IKE 与 ESP：控制面与数据面](02_architecture/2.1_two_protocols.md)
  * [2.2 安全关联与 SPI：一把钥匙一个方向](02_architecture/2.2_sa_and_spi.md)
  * [2.3 SADB 与 SPD：XFRM 的两张表](02_architecture/2.3_sadb_spd.md)
  * [2.4 传输模式与隧道模式](02_architecture/2.4_transport_tunnel.md)
  * [本章小结](02_architecture/summary.md)

* [第三章 密钥体系：从 SKEYSEED 到 ESP 密钥](03_key_hierarchy/README.md)
  * [3.1 SKEYSEED：一切 IKE 密钥的种子](03_key_hierarchy/3.1_skeyseed.md)
  * [3.2 七把钥匙：SK_d / SK_e* / SK_a* / SK_p*](03_key_hierarchy/3.2_seven_keys.md)
  * [3.3 CHILD_SA 密钥材料：KEYMAT 的派生与切分](03_key_hierarchy/3.3_child_keymat.md)
  * [3.4 PFS：CREATE_CHILD_SA 里的第二次 DH](03_key_hierarchy/3.4_pfs.md)
  * [本章小结](03_key_hierarchy/summary.md)

## 第二部分：协议篇

* [第四章 IKEv2 协议详解](04_ikev2/README.md)
  * [4.1 IKE 头部：SPI、交换类型与标志](04_ikev2/4.1_ike_header.md)
  * [4.2 四种交换：一次会话用到的三种](04_ikev2/4.2_four_exchanges.md)
  * [4.3 载荷一览：SA / KE / Nonce / ID / CERT / AUTH / TS / Notify](04_ikev2/4.3_payloads.md)
  * [4.4 提案协商：SA 载荷怎么选](04_ikev2/4.4_proposal_matching.md)
  * [本章小结](04_ikev2/summary.md)

* [第五章 报文字节级解析](05_wire_format/README.md)
  * [5.1 IKE 头与 SA 载荷比特布局](05_wire_format/5.1_ike_header_bits.md)
  * [5.2 IKE_SA_INIT 逐字节](05_wire_format/5.2_sa_init_byte_by_byte.md)
  * [5.3 IKE_AUTH：密文分界线](05_wire_format/5.3_ike_auth_boundary.md)
  * [5.4 CREATE_CHILD_SA：隧道模式第二条 CHILD_SA](05_wire_format/5.4_create_child_sa.md)
  * [5.5 ESP 帧逐字段](05_wire_format/5.5_esp_frame.md)
  * [5.6 十六帧全景：full-session.pcap 导读](05_wire_format/5.6_session_panorama.md)
  * [本章小结](05_wire_format/summary.md)

* [第六章 证书与身份认证](06_identity/README.md)
  * [6.1 实验室 PKI：三张 ECDSA-256 证书](06_identity/6.1_lab_pki.md)
  * [6.2 CERTREQ 与 CERT：证书在线上怎么传](06_identity/6.2_cert_exchange.md)
  * [6.3 AUTH 载荷：签的到底是什么](06_identity/6.3_auth_payload.md)
  * [6.4 身份匹配的坑：为什么 swanctl 要写完整 DN](06_identity/6.4_dn_matching.md)
  * [本章小结](06_identity/summary.md)

* [第七章 密码套件与协商](07_cipher_suites/README.md)
  * [7.1 IKE 套件：aes256-sha384-ecp256](07_cipher_suites/7.1_ike_suite.md)
  * [7.2 ESP 套件：AES-256-GCM（AEAD）](07_cipher_suites/7.2_esp_aead.md)
  * [7.3 协商在抓包里怎么看](07_cipher_suites/7.3_on_the_wire.md)
  * [7.4 选择速查](07_cipher_suites/7.4_cheatsheet.md)
  * [本章小结](07_cipher_suites/summary.md)

* [第八章 SA 生命周期](08_lifecycle/README.md)
  * [8.1 时间参数：rekey_time 与 expires](08_lifecycle/8.1_timers.md)
  * [8.2 换钥：rekey 与 reauth](08_lifecycle/8.2_rekey.md)
  * [8.3 ESP 序号与抗重放窗口](08_lifecycle/8.3_replay_window.md)
  * [8.4 保活与判死：DPD 与 NAT-T keepalive](08_lifecycle/8.4_liveness.md)
  * [本章小结](08_lifecycle/summary.md)

## 第三部分：攻防与实战篇

* [第九章 攻击面分析](09_attacks/README.md)
  * [9.1 威胁模型与安全目标](09_attacks/9.1_threat_model.md)
  * [9.2 IKE_SA_INIT：明文阶段暴露了什么](09_attacks/9.2_sa_init_exposure.md)
  * [9.3 重放与降级](09_attacks/9.3_replay_downgrade.md)
  * [9.4 PSK 的固有问题](09_attacks/9.4_psk_traps.md)
  * [9.5 泄露面总结：ESP 不加密什么](09_attacks/9.5_leaks_summary.md)
  * [本章小结](09_attacks/summary.md)

* [第十章 动手实验室](10_lab/README.md)
  * [10.1 快速开始：不跑 Docker 也能读](10_lab/10.1_quickstart.md)
  * [10.2 完整复跑：generate-learning-artifacts.sh](10_lab/10.2_full_run.md)
  * [10.3 Wireshark 与 tshark：过滤器与 ESP 解密](10_lab/10.3_wireshark.md)
  * [10.4 容器里看状态：swanctl 与 ip xfrm](10_lab/10.4_xfrm.md)
  * [10.5 排障指南](10_lab/10.5_troubleshooting.md)
  * [本章小结](10_lab/summary.md)

* [第十一章 真实世界部署](11_deployments/README.md)
  * [11.1 Linux 全栈：strongSwan 与 XFRM](11_deployments/11.1_linux.md)
  * [11.2 典型场景：站点间、远程接入与云内加密](11_deployments/11.2_scenarios.md)
  * [11.3 与 MACsec 叠加：两层加密的分工](11_deployments/11.3_stack_with_macsec.md)
  * [11.4 运维清单](11_deployments/11.4_operations.md)
  * [本章小结](11_deployments/summary.md)

* [第十二章 与 MACsec / TLS / WireGuard 对比](12_comparison/README.md)
  * [12.1 四协议横向总表](12_comparison/12.1_overview.md)
  * [12.2 IPsec vs MACsec](12_comparison/12.2_vs_macsec.md)
  * [12.3 IPsec vs TLS 与 WireGuard](12_comparison/12.3_vs_tls_wireguard.md)
  * [12.4 怎么选：叠加使用](12_comparison/12.4_choosing.md)
  * [本章小结](12_comparison/summary.md)

## 第四部分：演进与参考

* [第十三章 标准演进](13_standards/README.md)
  * [13.1 从 IKEv1 到 IKEv2](13_standards/13.1_ike_history.md)
  * [13.2 算法与扩展的现代化](13_standards/13.2_modernization.md)
  * [13.3 实现生态：strongSwan / libreswan / 内核 XFRM](13_standards/13.3_ecosystem.md)
  * [本章小结](13_standards/summary.md)

* [附录](14_appendix/README.md)
  * [附录 A：术语表（中英对照）](14_appendix/A_glossary.md)
  * [附录 B：FAQ 十二问](14_appendix/B_faq.md)
  * [附录 C：实验室规格](14_appendix/C_spec.md)
  * [附录 D：学习抓包导读](14_appendix/D_reports.md)
