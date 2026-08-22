## 本章小结

本章把 16 帧参考抓包逐字节过了一遍：先立尺（头部与 SA 布局），再逐段拆（SA_INIT、密文分界、CREATE_CHILD_SA、ESP），最后合成一张全景表。

### 1. 核心要点回顾

**两把尺子**：IKE 头 28 字节（SPI 对/类型/Flags/MID/长度）与 SA 载荷"提案-变换-属性"三层结构；通用载荷头 4 字节、长度含自身、Next Payload 串链。

**IKE_SA_INIT**：明文载荷链 SA(48)+KE(72)+Ni(36)+Notify×5 ≈ 244 字节；两个 NAT 探测 Notify 决定了后续端口漂移与 UDP 封装；CERTREQ 在第 2 帧就点名 CA。

**密文分界**：第 3 帧起端口 4500 + Non-ESP Marker，可见信息骤减为 IKE 头 + 一个类型 46 容器（IV+密文+校验和）；内情靠 charon 日志——IDi/CERT/AUTH/SA/TSi/TSr 全在密文侧。

**CREATE_CHILD_SA**：326×2 对称帧，载荷 `[ SA No KE TSi TSr ]`——"No KE"= Nonce+KE，KE 即 PFS；复用 IKE SA 比另起 SA_INIT 便宜。

**ESP 帧**：SPI(4)+序号(4)+IV(8)+密文+ICV(16)；SPI/序号是 GCM 的 AAD；154 字节 = 信封 34 + 头 8 + IV 8 + 密文（内层 IP+ICMP）+ ICV 16；nonce = salt‖IV，序号耗尽前必须 rekey。

### 2. 知识框架

```mermaid
graph TB
    subgraph "Chapter 5 framework"
    A["16 frames"] --> B["1-2 SA_INIT: all plaintext"]
    A --> C["3-4 AUTH: header only, port 4500"]
    A --> D["5-6 CREATE_CHILD_SA: NoKE = PFS"]
    A --> E["7-16 ESP: SPI+seq visible"]
    B --> F["rulers: header 28B,<br/>SA 3-layer"]
    E --> G["154B arithmetic,<br/>nonce = salt||IV"]
    end
```

图 5-3：第五章知识框架

### 3. 延伸思考

1. 把第 3 帧的 IV 改一个字节再重放，接收端会在哪一步丢弃？（先查 SA、先验 ICV、还是先解密？）
2. 第 1 帧里 Ni 是 32 字节——换成 16 字节会削弱什么？（提示：SKEYSEED 的两个输入各自的贡献。）
3. 若在 5.6.2 的时间轴上把 ping 改成 10000 个包，协议栈上哪个字段最先"用完"？

## 与后续章节的关联

- **后续章节深化**：[第六章](../06_identity/README.md)解释 CERTREQ/CERT/AUTH 三兄弟的密码学内容；[第七章](../07_cipher_suites/README.md)解释四变换与 GCM 的选择
- **框架指导**：[8.3 节](../08_lifecycle/8.3_replay_window.md)展开 ESP 序号的窗口裁决；[9.2 节](../09_attacks/9.2_sa_init_exposure.md)从攻方视角重估明文阶段
- **动手路径**：[10.1 节](../10_lab/10.1_quickstart.md)起全部围绕这份 pcap 展开

[第六章](../06_identity/README.md)将进入证书与身份认证：实验室 PKI 的三张 ECDSA-256 证书、CERTREQ 与 CERT 的在线交换、AUTH 载荷到底签了什么，以及那次真实的 AUTHENTICATION_FAILED 排障。

---

> 📝 **发现错误或有改进建议？** 欢迎提交 [Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) 或 [PR](https://github.com/johnfu-ai/IPsec_Lab/pulls)。
