# 第六章 证书与身份认证

IKE_SA_INIT 造出了加密通道，但还剩一个根本问题：**对端真的是我要找的那台机器吗？** IKE_AUTH 交换回答这个问题。本章围绕实验室的 ECDSA-256 证书体系展开：PKI 怎么搭、证书在线上怎么传、AUTH 载荷的签名到底覆盖什么，最后复盘一次真实的认证失败——它把"身份匹配"这个最容易踩的坑演示得淋漓尽致。

本章主要内容包括：

- **6.1 实验室 PKI：三张 ECDSA-256 证书**：CA/服务端/客户端证书的字段与用途
- **6.2 CERTREQ 与 CERT：证书在线上怎么传**：从点名 CA 到证书链验证
- **6.3 AUTH 载荷：签的到底是什么**：签名对象、SK_p 的角色与防重放绑定
- **6.4 身份匹配的坑：为什么 swanctl 要写完整 DN**：一次 AUTHENTICATION_FAILED 的完整复盘

通过本章的学习，读者将能够读 X.509 字段做 IPsec 身份排障，并准确说出"证书验证通过"与"身份匹配通过"是两道独立的关卡。

```mermaid
graph TB
    CA["IPsec Lab Root CA<br/>CN=IPsec Lab Root CA, 10y"] -->|"signs serverAuth"| SC["server.pem<br/>CN=ipsec-server.lab.local, SAN ip:10.10.0.20"]
    CA -->|"signs clientAuth"| CC["client.pem<br/>CN=ipsec-client.lab.local, SAN ip:10.10.0.10"]
    SC & CC -->|"cert + AUTH in IKE_AUTH"| V["mutual ECDSA-256 authentication"]
```
