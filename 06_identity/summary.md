## 本章小结

本章拆完了 IKE_AUTH 的认证机制：PKI 的搭法、证书的在线传递、AUTH 签名的对象，以及身份匹配的深坑。

### 1. 核心要点回顾

**实验室 PKI**：自签 CA（10 年）+ 两张 ECDSA-256 终端证书（2 年），server/client 各带 `serverAuth`/`clientAuth` 标志与 IP SAN；私钥不出现在线上，strongSwan 从 x509/x509ca/private 目录装载。

**证书在线传递**：CERTREQ（SA_INIT 明文段）点名信任的 CA；CERT（IKE_AUTH 密文内）携带证书本体、双向各发一张、只发终端证书。接收方四道门：链验证、有效期、keyUsage、身份匹配——**证书有效 ≠ 身份匹配**。

**AUTH 载荷**：ECDSA-with-SHA256 签名，对象 = 此前全部会话报文 + `prf(SK_pi, IDi)` + 对端 Nonce——把证书身份、会话密钥、对端在场性焊在一起，防签名挪用与重放。签名方案与前向保密解耦。

**DN 匹配坑**：strongSwan 6 严格匹配 subject DN；`CN=xxx`（一行 DN）≠ 证书的三行 subject。参考日志里两次 `AUTHENTICATION_FAILED` 即此因，修复 = swanctl 写完整 DN。排障三板斧：`pki --print` 对 subject、grep 两边 id、读服务端日志。

### 2. 知识框架

```mermaid
graph TB
    subgraph "Chapter 6 framework"
    A["lab PKI: CA + 2 ECDSA certs"] --> B["CERTREQ names the CA"]
    B --> C["CERT travels inside ciphertext"]
    C --> D["4 gates: chain / validity / flag / ID match"]
    D --> E["AUTH: sign session + prf(SK_p, ID) + peer nonce"]
    E --> F["DN strict match = the real trap"]
    end

    F --> F1["short CN failed twice,<br/>full DN succeeded"]
```

图 6-3：第六章知识框架

### 3. 延伸思考

1. 把 CA 私钥泄露给攻击者：在什么条件下他们能冒充服务端？实验室里哪一层配置还能拦住（或拦不住）他们？
2. 为什么 CERTREQ 可以在明文阶段发，而 CERT 必须等密文阶段？各泄露什么？
3. 用 SAN（`id = 10.10.0.10`）替代 DN 匹配，排障路径会怎么变？两种写法各适合什么部署形态？

## 与后续章节的关联

- **后续章节深化**：[第七章](../07_cipher_suites/README.md)讲证书里那把 ECDSA 钥匙之外的三类算法
- **框架指导**：[9.2 节](../09_attacks/9.2_sa_init_exposure.md)从攻方视角看"如果 AUTH 环节配置松了会怎样"；[13.3 节](../13_standards/13.3_ecosystem.md)谈 strongSwan 5→6 的行为变化
- **动手路径**：`make pki` 重新生成整棵证书树，再走一遍 [10.2 节](../10_lab/10.2_full_run.md)的完整复跑

[第七章](../07_cipher_suites/README.md)将展开密码套件：IKE 的四变换组合（aes256-sha384-ecp256）、ESP 的 AEAD（AES-256-GCM）、协商结果在抓包与状态里的读法，以及一份选择速查表。

---

> 📝 **发现错误或有改进建议？** 欢迎提交 [Issue](https://github.com/johnfu-ai/IPsec_Lab/issues) 或 [PR](https://github.com/johnfu-ai/IPsec_Lab/pulls)。
