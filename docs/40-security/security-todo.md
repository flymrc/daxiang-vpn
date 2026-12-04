# 安全与抗封改进 TODO

本文件记录已确认要做、但尚未落地的安全与抗封改进项。按优先级排列。
背景讨论：客户端是否可被裸代理（直接下发代理 IP）替代——结论是不可，
隧道方案在抗 GFW 识别、保护出口 IP、穿透住宅 NAT 上不可替代，详见各项「原因」。

P0 各项已由 [Hub 安全审查报告 2026-06-04](../40-security/security-audit-2026-06-04.md) 实测确认。

## P0：私钥与凭证安全（必须先做）

这两项解决当前实现里真实存在的安全洞，与「要不要客户端」无关，应一起做。

### 1. Hub 启用 TLS

- 现状：Hub 用明文 HTTP 监听（`http.ListenAndServe`，[main.go:26](../../hub/main.go#L26)），
  bootstrap 响应里直接下发 WireGuard 私钥（[server.go:55-61](../../hub/internal/auth/server.go#L55-L61)）。
- 2026-07-01 状态澄清：Hub 管理控制台已经通过 Caddy 提供
  `https://jp-proxy.ruichao.dev/admin/`，但这只覆盖 admin 管理面,不能等同于客户端
  bootstrap 已安全。
- 2026-07-01 迁移进展：生产 Caddy 已提供 `https://jp-proxy.ruichao.dev/api/client/*`
  和 `/healthz` 到 `127.0.0.1:18080` 的 HTTPS 反代；客户端代码已改为默认使用
  `https://jp-proxy.ruichao.dev`。客户端发布和公网 `18080/tcp` 收口仍需按 runbook
  分步执行后才算关闭 P0-1。
- 风险：私钥与 token 经明文 HTTP 在中国↔日本这条最敌对的链路上传输，可被中间人窃听/篡改。
- 方案（二选一）：
  - 在 Hub 前置反向代理（Caddy/Nginx）终止 TLS，对外只暴露 HTTPS。
  - 或在 Go 服务内直接 `ListenAndServeTLS`。
- 验收：客户端只通过 HTTPS 访问 `/api/client/bootstrap`；明文 HTTP 不再对外。

### 2. 私钥客户端本地生成，只上报公钥

- 现状：私钥存在 Hub（[store.go:45-48](../../hub/internal/auth/store.go#L45-L48)），
  经 HTTP 下发给客户端。私钥同时存在于 Hub + 链路 + 客户端三处。
- 2026-07-01 迁移进展：CLI 已实现本地生成/复用 `ZHVPN_HOME/wireguard/client.key`,
  bootstrap 请求上报 `wireguard_public_key`;生产 Hub 已部署新 `zhhub`,可校验公钥、
  `wg set` 应用 peer,并在新协议响应中省略 `wireguard.private_key`。仍需分发新客户端,
  再清理 `tokens.yaml` 中 legacy `private_key` 后才算关闭。
- 目标：客户端首次启动时本地生成 WireGuard 密钥对，私钥永不离开设备，
  login/bootstrap 时只把【公钥】上报给 Hub，Hub 用公钥配置 peer，从不接触私钥。
- 好处：
  - 消除明文链路上的私钥泄露；公钥泄露无所谓（本就公开）。
  - 攻击面从三处收缩到客户端一处；Hub 被入侵也拿不到任何客户端私钥。
  - Hub 不再是「私钥金库」，消除单点全灭风险。
  - 符合架构文档既定规则「私钥尽量只保存在所属设备上」（[系统架构](../10-architecture/system-architecture.md#L391-L392)）。
- 依赖：必须配合 P0-1 的 TLS 一起做——TLS 不是为了保护公钥（公钥不怕看），
  而是防止上报的公钥被中间人篡改替换，并保护 token 本身不被窃听。
- 验收：Hub 的 tokens 配置里不再出现任何客户端私钥；客户端本地持有私钥。

## P1：抗封升级（被针对性封 WireGuard 时启用）

- 现状：客户端走用户态 WireGuard 隧道（[singbox.go:92-111](../../shared/proxy/singbox.go#L92-L111)）。
  加密优于裸代理，但 WireGuard 握手有可识别指纹、且是 UDP，可能被 GFW 识别/限速/阻断。
- 目标：在 sing-box 引擎中启用伪装成正常 TLS 的协议（Shadowsocks+插件 / Trojan / VLESS+Reality），
  让流量「藏进人群」，而不是自研私有混淆。
- 为什么不自研混淆：私有指纹全球唯一、无人测试、封它零误伤，等于单挑国家级系统持续升级，几乎稳输；
  正确做法是复用社区方案。sing-box 已内置这些协议，只是引擎里特意没注册以缩小体积
  （[engine.go:78-84](../../shared/proxy/engine.go#L78-L84)），升级 ≈ 注册多几行 + 改 Hub 配置。
- 代价（需提前评估）：
  - Trojan 需域名 + 真实 TLS 证书，最好背一个正常网站作门面（门面放 Hub，住宅出口做不了）。
  - VLESS+Reality 免域名但需挑稳定的「借壳」目标站，实现/版本敏感。
  - 套 TLS 比裸 WireGuard 多一层加解密与握手 RTT，在本就高延迟的中日链路上可感知。
  - 运维复杂度上升：证书续期、借壳维护、参数对齐。
- 触发条件：当观测到 WireGuard 隧道被针对性阻断/限速时优先做此项。

## 运维加固（来自 [安全审查 2026-06-04](../40-security/security-audit-2026-06-04.md)）

服务器层面的加固项，与代码改动独立。详细背景见审查报告。

- [x] **防火墙**（审查 #3）—— 2026-06-04 完成。装并启用 ufw，默认 deny incoming，
  仅放行 `22/tcp`、`51820/udp`、`18080/tcp`（18080 待 TLS 后收）。修复记录见审查报告。
- [x] **fail2ban 防爆破**（审查 #5）—— 2026-06-04 完成。仅 sshd jail，banaction=ufw，
      运维来源段加白；启动即封爆破 IP。修复记录见审查报告。
- [ ] **关闭 SSH 密码登录**（审查 #4）—— 关 `PasswordAuthentication` 与 root 密码登录。
      前置条件：所有要登录的机器公钥须先加入 `authorized_keys`（否则只有密码的机器登不上）。
      操作有锁死风险，需用回滚兜底手法。当前因待定其他机器密钥下发而搁置。
      2026-10-05 已追加 Windows `xuotq@xuotq` 公钥并实测免密登录，指纹见 [server-access](../20-operations/runbooks/server-access.md)。本次未更改 SSH 服务配置，不能据此把关闭密码登录标记为完成。
- [x] **apt 安全更新**（审查 #6）—— 2026-06-04 完成，剩余安全包 0。
      顺带修复 `ssh` 开机自启（原 disabled，重启会登不上）。无内核更新故未重启。
      遗留：libc6/apparmor 建议低峰重启收尾（非必须）。
- [x] **admin SQLite 容量防护** —— 2026-07-01 完成。`audit_events` 与
      `admin_login_attempts` 使用 retention + 最大行数双重上限,并定期
      `wal_checkpoint(TRUNCATE)`;自由文本写入时做长度限制,避免日志表或 WAL 文件撑爆磁盘。
- [x] **admin 敏感值默认脱敏 + 按需 reveal** —— 2026-07-01 完成。授权码列表默认只返回
      `masked_token` 和稳定 hash id;管理员点击眼睛时才单项读取完整 token,并写
      `admin.reveal_token` 审计。出口公网 IP 也按需经出口代理探测,未登录访问 reveal API
      返回 401。完整 token 不写审计、不写文档。
- [x] **重启收尾** —— 2026-06-04 完成。重启前实证确认两个保命点（SSH 可连、客户机自动恢复），
      重启后 SSH 5 秒恢复、全部服务自启、ufw/ip_forward 恢复、端到端出口 IP 与基线一致（118.158.252.9）。
- [ ] **zhhub 降权运行**（审查 #7）—— 现以 root 运行，改用专用低权限用户。
- [ ] **bootstrap 审计日志 + 限流**（审查 #8）—— 记录来源/token 命中/时间，加频率限制。

## 不做（已评估否决）

### 裸代理（直接给客户机代理 IP，去掉客户端）

否决原因：
- 抗 GFW：HTTP/SOCKS5 握手与目标域名明文可见，IP 存活以小时~天计。
- 出口 IP 存活：出口 IP 暴露给全员，一个被封全员同时挂，且无法轮换保护。
- NAT 穿透：日本住宅宽带多在运营商 NAT 后，无可直连公网端口，
  「住宅机开放端口直连」物理上不成立——这正是现有「住宅机主动连 Hub」拓扑的原因
  （[系统架构](../10-architecture/system-architecture.md#L44-L45)）。
- 凭证管控：仅靠代理账号密码，弱于现有 token 的即时启停/过期（[store.go:65-81](../../hub/internal/auth/store.go#L65-L81)）。

裸代理唯一优势是设备覆盖 + 零分发；若该诉求强烈，正解是换更通用的隧道形态
（如订阅链接 + 通用客户端），而非退回裸代理。

## Android 出口远程控制安全约束

- Android 远程控制采用自研 Go SSH 控制面 `zhandroid-control` over WireGuard，只允许监听 `10.66.0.101:2022`。
- 禁止监听 `0.0.0.0` 或蜂窝/WiFi 公网接口。
- 只允许 SSH key 登录，禁用密码登录；真实 `authorized_keys` 和私钥不得入库。
- 远程控制通道只作为运维入口，不替代 Hub 侧健康检查和本机 watchdog 自愈。

2026-12-04 已收紧手机管理端口的 WireGuard 转发。SSH 限指定管理 peer，ADB 经 Hub 跳转。[线上验收](../90-history/worklogs/2026-12-04-vpn-hardening.md)

## 2026-10-06 本地 Steelman 安全切片

开发分支已建立 [CLI JSON 合同与 SDK 诊断脱敏](../30-implementation/cli-json-contract-v1.md)、[设备授权离线模型](../30-implementation/device-auth-foundation.md)和[CLI 代理租约核心](../30-implementation/system-proxy-lease-foundation.md)。数据库排队替换、过期 apply、策略 slice 别名以及损坏 journal 的拒绝路径已纳入回归。授权模型使用 fake 数据面，租约核心没有接入真实 CLI；不能据此勾选生产有效撤销、权限安装、reverse TLS 或全局代理集成。

当前 token 的启停/到期只描述 API 授权判断，不能推定已经建立的 WG peer 或 reverse stream 同时失权。credential/API 接线、真实 WG 执行与到期调度、手机 mTLS、legacy 收口和正式发行继续按 [Steelman 清单](../30-implementation/zhvpn-steelman-refactor-plan.md)与既有 campaign 迁移门禁执行。


## 2026-10-07 本地接线

CLI 代理租约已进入真实引擎控制器，GUI 新建 v2 只调用 CLI。Hub 设备签名 API、后台调度和 reverse tcp-tls 通过过合成端到端回归。[运行时接线](../30-implementation/steelman-runtime-integration.md) 记录历史接入过程。2026-12-04 反连已上线双向 TLS，生产旧授权和正式发行迁移仍待独立验证。

第五波[设备代理启动](../30-implementation/v2-proxy-bootstrap.md)补齐 credential→本地持有 WG 私钥→正常 TLS 当前配置投影→实际 sing-box/WG 流量。隔离 Windows CLI 与 Linux 用户态 fixture 已验证撤销后新请求失败、旧任务/重建不恢复权限及受保护 peer 保留。30秒 projection 是启动时的当前授权校验，不是离线签名或持续会话租约；同owner整状态回放、已建会话撤销SLA、生产权限/防火墙及legacy导入/campaign仍未关闭。没有授权来源/route profile时不能落回旧10.66路由。

已实测 NO-GO：initial reconciliation 部分失败时，新 TLS API 不监听，但外部 WG 的残留旧 peer 仍可能访问 target。API 启动 gate 不能代替 WG/proxy 的完整启动屏障；须与持续撤销和部署生命周期一起落实后再评估 G01/P4.G。
